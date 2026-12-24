import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/ui/features/search/widget/search_settings_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_session.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// `/search/input` before a query is submitted.
///
/// Empty field: where the search runs (scope / content types, both open the
/// search settings sheet) and Recent Searches. Typing: the submit row, the
/// recents that match, and the matching History / Favorite entries.
/// forui tile groups throughout, so every row shares one icon column.
class MobileSearchSuggest extends ConsumerWidget {
  const MobileSearchSuggest({
    super.key,
    required this.query,
    required this.onSubmit,
  });

  final String query;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final notifier = ref.read(searchPageProvider.notifier);
    final colors = context.theme.colors;
    final needle = query.trim().toLowerCase();
    final typing = needle.isNotEmpty;

    final recents = state.history
        .where((e) => !typing || e.toLowerCase().contains(needle))
        .take(6)
        .toList();

    // the Library halves of the same search
    final histories = !typing
        ? const <History>[]
        : ref
              .watch(historyPageProvider.select((s) => s.history))
              .where((e) => e.title.toLowerCase().contains(needle))
              .take(4)
              .toList();
    final favorites = !typing
        ? const <Favorite>[]
        : ref
              .watch(favoritePageProvider.select((s) => s.favorites))
              .where((e) => e.title.toLowerCase().contains(needle))
              .take(4)
              .toList();

    // single remove: no prompt, undo toast
    void remove(String entry) {
      final before = state.history;
      notifier.removeHistory(entry);
      showUndoToast(
        title: 'search.removed_query'.i18n.fill({'query': entry}),
        icon: FLucideIcons.history,
        onUndo: () => notifier.restoreHistory(before),
      );
    }

    // bulk: one confirm naming the count
    Future<void> clearAll() async {
      final count = '${state.history.length}';
      final ok = await showMiruDialog<bool>(
        context: context,
        builder: (context, style, animation) => MiruDialog(
          style: style,
          animation: animation,
          direction: Axis.vertical,
          title: Text('search.clear_history_title'.i18n.fill({'count': count})),
          body: Text('search.clear_history_body'.i18n),
          actions: [
            FButton(
              variant: .destructive,
              onPress: () => Navigator.of(context).pop(true),
              child: Text(
                'search.clear_history_action'.i18n.fill({'count': count}),
              ),
            ),
            FButton(
              variant: .outline,
              onPress: () => Navigator.of(context).pop(false),
              child: Text('common.cancel'.i18n),
            ),
          ],
        ),
      );
      if (ok ?? false) notifier.clearHistory();
    }

    final sections = <Widget>[
      if (typing)
        FTileGroup(
          children: [
            FTile(
              prefix: const Icon(FLucideIcons.search),
              title: Text(
                searchPlural(
                  'search.search_in_sources',
                  state.searchScopePackages.length,
                ).i18n.fill({
                  'query': query.trim(),
                  'count': '${state.searchScopePackages.length}',
                }),
              ),
              suffix: const Icon(FLucideIcons.cornerDownLeft),
              onPress: () => onSubmit(query),
            ),
          ],
        )
      else
        FTileGroup(
          label: Text('search.search_in'.i18n),
          divider: .indented,
          children: [
            FTile(
              prefix: const Icon(FLucideIcons.blocks),
              title: Text('search.sources'.i18n),
              details: Text(_scopeDetails(state)),
              suffix: const Icon(FLucideIcons.chevronRight),
              onPress: showSearchSettingsSheet,
            ),
            FTile(
              prefix: const Icon(FLucideIcons.shapes),
              title: Text('search.content_types'.i18n),
              details: Text(_typeDetails(state)),
              suffix: const Icon(FLucideIcons.chevronRight),
              onPress: showSearchSettingsSheet,
            ),
          ],
        ),
      if (recents.isNotEmpty)
        FTileGroup(
          label: Text('extension.recent_searches'.i18n),
          divider: .indented,
          children: [
            for (final entry in recents)
              FTile(
                style: SearchDeltas.compactSuffixTile,
                prefix: Icon(
                  FLucideIcons.history,
                  color: colors.mutedForeground,
                ),
                title: Text(entry),
                suffix: FButton.icon(
                  variant: .ghost,
                  semanticsLabel: 'common.delete'.i18n,
                  onPress: () => remove(entry),
                  child: Icon(FLucideIcons.x, color: colors.mutedForeground),
                ),
                onPress: () => onSubmit(entry),
              ),
            // bulk + rare: last row of its own list
            if (!typing)
              FTile(
                variant: .destructive,
                prefix: const Icon(FLucideIcons.trash2),
                title: Text('search.clear_history'.i18n),
                onPress: clearAll,
              ),
          ],
        ),
      if (histories.isNotEmpty)
        FTileGroup(
          label: Text('common.history'.i18n),
          divider: .indented,
          children: [
            for (final entry in histories)
              FTile(
                prefix: const Icon(FLucideIcons.history),
                title: Text(entry.title),
                subtitle: _sourceName(ref, entry.package),
                onPress: () => openHistoryWatchSession(
                  context: context,
                  ref: ref,
                  history: entry,
                ),
              ),
          ],
        ),
      if (favorites.isNotEmpty)
        FTileGroup(
          label: Text('favorite.name'.i18n),
          divider: .indented,
          children: [
            for (final entry in favorites)
              FTile(
                prefix: const Icon(FLucideIcons.heart),
                title: Text(entry.title),
                subtitle: _sourceName(ref, entry.package),
                onPress: () {
                  final meta = findMeta(ref, entry.package);
                  if (meta != null) openDetail(context, meta, entry.url);
                },
              ),
          ],
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(kPageGutter, 8, kPageGutter, 32),
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 24),
          sections[i],
        ],
      ],
    );
  }

  static Widget? _sourceName(WidgetRef ref, String package) {
    final name = findMeta(ref, package)?.name;
    return name == null ? null : Text(name);
  }

  static String _scopeDetails(SearchPageState state) =>
      switch (state.scopeMode) {
        SearchScopeMode.pinned => 'search.pinned_count'.i18n.fill({
          'count': '${state.existedPinnedExtensions.length}',
        }),
        SearchScopeMode.all => 'search.all_count'.i18n.fill({
          'count': '${state.visibleMetaData.length}',
        }),
        SearchScopeMode.specific => 'search.selected_short'.i18n.fill({
          'count': '${state.specificPackages.length}',
        }),
      };

  static String _typeDetails(SearchPageState state) {
    if (state.contentTypes.length == kSearchContentTypes.length) {
      return 'search.all'.i18n;
    }
    return [
      for (final type in kSearchContentTypes)
        if (state.contentTypes.contains(type))
          switch (type) {
            ExtensionType.bangumi => 'search.tab_anime'.i18n,
            ExtensionType.manga => 'search.tab_manga'.i18n,
            _ => 'search.tab_novel'.i18n,
          },
    ].join(', ');
  }
}
