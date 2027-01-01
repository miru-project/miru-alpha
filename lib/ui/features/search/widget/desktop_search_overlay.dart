import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/search/widget/search_scope.dart';
import 'package:miru_alpha/ui/core/core/blur.dart';
import 'package:miru_alpha/ui/core/core/glass_panel.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/search/widget/global_search_bar.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Desktop header search. Its scope follows the page on screen
/// ([useSearchScope]):
///  * global (Home and every page without a list) — "Search all sources",
///    opens the overlay in global mode;
///  * source (`/search/single`) — "Search in <source>", overlay in single
///    mode, showing that page's query;
///  * favorites / extensions — "Filter …", focuses the page's own filter
///    field (find-in-page; no second input over the list) and mirrors its
///    query.
/// Ctrl/⌘ K opens the overlay everywhere; Ctrl/⌘ F focuses a page filter.
class SearchTrigger extends HookConsumerWidget {
  const SearchTrigger({super.key, this.trailing, this.compact = false});

  /// Optional control rendered inside the field after the shortcut chip.
  final Widget? trailing;

  /// The shell header's compact geometry: 32px-tall input. The
  /// window-bar trigger keeps the default (taller, blurred).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useSearchScope(context, ref);
    final (path, _) = useRouteLocation(context);

    // The active text of THIS scope only — a query from another scope never
    // leaks into the label (the global keyword showed on every page).
    final query = switch (scope.kind) {
      SearchScopeKind.source => ref.watch(
        searchPageSingleProviderProvider.select((e) => e.query),
      ),
      SearchScopeKind.favorites => ref.watch(
        favoritePageProvider.select((e) => e.query),
      ),
      SearchScopeKind.extensions => ref.watch(
        extensionViewModelProvider.select((e) => e.query),
      ),
      // Global keyword only where its results are on screen.
      SearchScopeKind.global =>
        path == '/search'
            ? ref.watch(searchPageProvider.select((e) => e.query))
            : '',
    };
    final hasText = query.isNotEmpty;

    final hint = switch (scope.kind) {
      SearchScopeKind.global => 'search.scope_all'.i18n,
      SearchScopeKind.source => 'search.scope_source'.i18n.replaceAll(
        '{name}',
        scope.source!.name,
      ),
      SearchScopeKind.favorites => 'search.scope_favorites'.i18n,
      SearchScopeKind.extensions => 'search.scope_extensions'.i18n,
    };

    void clearQuery() => switch (scope.kind) {
      SearchScopeKind.source =>
        ref.read(searchPageSingleProviderProvider.notifier).setQuery(''),
      SearchScopeKind.favorites =>
        ref.read(favoritePageProvider.notifier).filterWithKeyword(''),
      SearchScopeKind.extensions =>
        ref.read(extensionViewModelProvider.notifier).filterByQuery(''),
      SearchScopeKind.global =>
        ref.read(searchPageProvider.notifier).setQuery(''),
    };

    void activate() => openSearchForScope(ref, scope);

    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final iconSize = compact ? 16.0 : 18.0;
    final shortcut = shortcutLabel(scope.isPageFilter ? 'F' : 'K');

    Widget body(Set<FTappableVariant> states) {
      final hovered = states.contains(FTappableVariant.hovered);
      final focused = states.contains(FTappableVariant.focused);
      return AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: compact ? 32 : 36,
        padding: EdgeInsets.only(left: compact ? 8 : 12, right: 4),
        decoration: BoxDecoration(
          // forui's own field colours; secondary means selected in the shell
          color: colors.card,
          borderRadius: compact
              ? context.theme.style.borderRadius.sm
              : context.theme.style.borderRadius.md,
          border: Border.fromBorderSide(
            BorderSide(
              color: focused || hasText
                  ? colors.primary
                  : hovered
                  ? colors.mutedForeground
                  : colors.border,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              scope.isPageFilter
                  ? FLucideIcons.listFilter
                  : FLucideIcons.search,
              size: iconSize,
              color: hasText ? colors.foreground : colors.mutedForeground,
            ),
            SizedBox(width: compact ? 6 : 8),
            Expanded(
              child: Text(
                hasText ? query : hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.sm.copyWith(
                  fontWeight: compact ? FontWeight.w500 : null,
                  color: hasText ? colors.foreground : colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(width: 4),
            // One trailing slot, fixed width-by-content: clear when there is
            // text, else the shortcut chip — never both (no reflow beyond
            // the swap, U-35).
            if (hasText)
              _ClearButton(onPress: clearQuery, compact: compact)
            else
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: _KbdChip(label: shortcut, compact: compact),
              ),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ],
        ),
      );
    }

    final trigger = FTappable(
      behavior: HitTestBehavior.opaque,
      semanticsLabel: hasText ? '$hint: $query' : hint,
      onPress: activate,
      builder: (context, states, _) => body(states),
    );
    return FTooltip(
      tipBuilder: (_, _) => Text('$hint ($shortcut)'),
      child: trigger,
    );
  }
}

/// Opens search for [scope]: page filters focus their page's field; the
/// rest open the overlay (which resolves the same scope itself).
void openSearchForScope(WidgetRef ref, SearchScope scope) {
  if (scope.isPageFilter &&
      ref.read(pageSearchFocusProvider.notifier).focus(scope.kind)) {
    return;
  }
  ref.read(searchPageProvider.notifier).setOpen(true);
}

/// The trigger's clear button: 24px target (U rubric minimum) around a
/// 14px glyph.
class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.onPress, required this.compact});
  final VoidCallback onPress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FTappable(
      semanticsLabel: 'search.clear_query'.i18n,
      onPress: onPress,
      builder: (context, states, _) => Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: states.contains(FTappableVariant.hovered)
              ? colors.muted
              : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          FLucideIcons.x,
          size: compact ? 14 : 16,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}

/// Keyboard-shortcut chip (kbd).
class _KbdChip extends StatelessWidget {
  const _KbdChip({required this.label, this.compact = true});
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: 1),
      decoration: BoxDecoration(
        color: compact ? colors.background : colors.muted,
        borderRadius: BorderRadius.circular(4),
        border: Border.fromBorderSide(BorderSide(color: colors.border)),
      ),
      child: Text(
        label,
        style: context.theme.typography.body.xs.copyWith(
          fontSize: compact ? 11 : null,
          // never louder than the hint beside it
          color: colors.mutedForeground,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Full-bleed blurred + dimmed backdrop shown behind the search popup.
/// Tapping it closes the popup.
class SearchBackdrop extends StatelessWidget {
  const SearchBackdrop({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Blur(
      blurDensity: 12,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(color: context.theme.colors.background.withAlpha(160)),
      ),
    );
  }
}

/// The centered, glass-panel search dialog with filter tabs, search input,
/// recent searches, frequent extensions, and info footer.
class SearchOverlayPopup extends HookConsumerWidget {
  const SearchOverlayPopup({super.key});

  void _submit(BuildContext context, WidgetRef ref, String value) {
    var keyword = value.trim();
    if (keyword.isEmpty) return;

    // History entries saved by tapping an extension chip carry a
    // `pkg:<packageName>` prefix. Strip it before searching: the raw prefix
    // must never become the keyword, and the extension itself is passed to
    // the backend explicitly with every request from the results page (the
    // Go core panics on a search request without a package).
    final pkgMatch = RegExp(r'^pkg:(\S+)\s*(.*)$').firstMatch(keyword);
    if (pkgMatch != null) {
      final pkg = pkgMatch.group(1)!;
      keyword = pkgMatch.group(2)!.trim();
      if (keyword.isEmpty) {
        // Extension-only entry (no keyword): open that extension's own page,
        // which searches with the extension always specified.
        final ext = ref
            .read(searchPageProvider)
            .metaData
            .where((e) => e.packageName == pkg)
            .firstOrNull;
        if (ext != null) {
          ref.read(searchPageProvider.notifier).setOpen(false);
          context.push('/search/single', extra: SearchPageParam(meta: ext));
        }
        return;
      }
    }

    ref.read(searchPageProvider.notifier)
      ..addHistory(keyword)
      ..setOpen(false);
    context.push('/search', extra: keyword);
  }

  /// Submit handler for single-extension mode: updates the active
  /// `/search/single` page's query instead of navigating to the global search.
  void _submitSingle(
    BuildContext context,
    WidgetRef ref,
    String value,
    ExtensionMeta meta,
  ) {
    final keyword = value.trim();
    final single = ref.read(searchPageSingleProviderProvider.notifier);
    // Enter is a commit like Apply: staged filters go with the query
    // (setQuery freezes the selection). An empty field just applies them.
    single.publishStagedFilters();
    if (keyword.isEmpty) {
      ref.read(searchPageProvider.notifier).setOpen(false);
      single.refreshFilterCatalogue();
      return;
    }
    ref.read(searchPageProvider.notifier).addHistory(keyword);
    single.setQuery(keyword);
    ref.read(searchPageProvider.notifier).setOpen(false);
  }

  /// Opens a library title's detail page (the overlay closes on the route
  /// change).
  static void _openLibrary(
    BuildContext context,
    WidgetRef ref,
    String package,
    String url,
  ) {
    final meta = ref
        .read(searchPageProvider)
        .metaData
        .where((m) => m.packageName == package)
        .firstOrNull;
    if (meta == null) return;
    ref.read(searchPageProvider.notifier).setOpen(false);
    openDetail(context, meta, url);
  }

  /// Sources for "Jump to a source": recently opened ones (newest first),
  /// else installed ones — visible and of the selected type either way.
  static List<ExtensionMeta> _jumpSources(SearchPageState state) {
    final inScope = [
      for (final m in state.metaData)
        if (sourceInScope(state, m)) m,
    ];
    final byPkg = {for (final m in inScope) m.packageName: m};
    final recent = [for (final p in state.recentExtensions) ?byPkg[p]];
    // None opened yet: installed ones by name, so the panel is useful on
    // the first open too.
    return (recent.isNotEmpty
            ? recent
            : (inScope..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              )))
        .take(GlobalSearchBody.maxSources)
        .toList();
  }

  static String _typeName(ExtensionType type) => switch (type) {
    ExtensionType.bangumi => 'media.video'.i18n,
    ExtensionType.manga => 'media.manga'.i18n,
    ExtensionType.fikushon => 'media.novel'.i18n,
    _ => 'common.all'.i18n,
  };

  /// Clears recent searches, undoable from the toast.
  static void _clearHistory(WidgetRef ref) {
    final notifier = ref.read(searchPageProvider.notifier);
    final before = ref.read(searchPageProvider).history;
    notifier.clearHistory();
    showUndoToast(
      title: 'search.history_cleared'.i18n,
      icon: FLucideIcons.history,
      onUndo: () => notifier.restoreHistory(before),
    );
  }

  /// Opens a source's own page, searching [query] there when typed.
  void _openSource(
    BuildContext context,
    WidgetRef ref,
    ExtensionMeta meta,
    String query,
  ) {
    final q = query.trim();
    final notifier = ref.read(searchPageProvider.notifier);
    if (q.isNotEmpty) notifier.addHistory(q);
    notifier.setOpen(false);
    context.push(
      '/search/single',
      extra: SearchPageParam(meta: meta, query: q.isEmpty ? null : q),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    // Scope from the ROUTE on screen. On a source page the panel has two
    // tabs — that source (default) and all sources; elsewhere it is the
    // all-sources search alone.
    final routeScope = useSearchScope(context, ref);
    // Library titles matched while typing: series collapsed to their latest
    // episode; hidden, uninstalled (can't open) or other-type sources left
    // out — the type row narrows the whole panel, not just the search.
    final rawWatched = ref.watch(historyPageProvider.select((s) => s.history));
    final rawFavorites = ref.watch(
      favoritePageProvider.select((s) => s.favorites),
    );
    final library = useMemoized(
      () {
        final usable = {
          for (final m in state.metaData)
            if (sourceInScope(state, m)) m.packageName,
        };
        return (
          watched: [
            for (final h in consolidateLatestBySeries(rawWatched))
              if (usable.contains(h.package)) h,
          ],
          // Newest first, like history: recency breaks match-tier ties.
          favorites: [
            for (final f in rawFavorites)
              if (usable.contains(f.package)) f,
          ]..sort((a, b) => b.date.compareTo(a.date)),
        );
      },
      [
        rawWatched,
        rawFavorites,
        state.metaData,
        state.hiddenExtensions,
        state.contentTypes,
      ],
    );
    final source = routeScope.source;
    final onSourceTab = useState(source != null);
    final singleMeta = onSourceTab.value ? source : null;
    final singleQuery = source == null
        ? null
        : ref.watch(searchPageSingleProviderProvider.select((e) => e.query));

    // Owned here so the Escape handler below can implement two-stage Esc:
    // first press clears the query, second (when already empty) closes.
    final searchController = useTextEditingController(
      text: singleMeta != null ? singleQuery : state.query,
    );
    // The field takes focus on open and on every tab switch: `autofocus`
    // alone never landed (the panel mounts outside a route's focus scope),
    // so Ctrl+K opened a panel you could not type into.
    final fieldFocus = useFocusNode();
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (fieldFocus.context != null) fieldFocus.requestFocus();
      });
      return null;
    }, [onSourceTab.value]);
    // Prefilled text arrives selected: typing replaces it, Enter repeats it.
    useEffect(() {
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
      return null;
    }, const []);
    // Switching tabs carries the typed text over ("this term, everywhere");
    // an empty field takes the new tab's own query.
    final fieldQuery = useMemoized(
      () => searchController.text.isNotEmpty
          ? searchController.text
          : (singleMeta != null ? singleQuery ?? '' : state.query),
      [onSourceTab.value],
    );

    // Source filters are a staged draft while the panel is open: Apply (or
    // Enter) publishes once; any other exit discards it
    // (_DesktopSearchOverlay). Started post-frame: no provider writes in build.
    useEffect(() {
      if (source == null) return null;
      Future.microtask(
        ref.read(searchPageSingleProviderProvider.notifier).beginFilterStaging,
      );
      return null;
    }, const []);

    // A menu disposed while open never reports closing: start and end each
    // panel at zero so Esc can't stay yielded forever.
    useEffect(() {
      desktopFilterMenusOpen.value = 0;
      return () => desktopFilterMenusOpen.value = 0;
    }, const []);
    // Two-stage Escape. Handled via a keyboard listener instead of a `Focus`
    // widget because the explicit `Focus` + the focusable `FButton`s inside
    // the panel trigger a Flutter semantics assertion
    // (`!semantics.parentDataDirty`) in the current SDK's semantics pass.
    //
    // Stage 1: text in the field → clear it and keep the popup open.
    // Stage 2: field already empty → close the popup. This is the single owner
    // of Esc handling for the whole overlay; `HardwareKeyboard` broadcasts to
    // every handler, so splitting stages across widgets cannot work reliably.
    final onSourceRef = useRef(onSourceTab.value);
    onSourceRef.value = onSourceTab.value;
    useEffect(() {
      bool handler(KeyEvent event) {
        if (event is! KeyDownEvent) return false;
        // Backspace in an empty field leaves the source tab for all
        // sources (search chips' convention); not consumed.
        if (event.logicalKey == LogicalKeyboardKey.backspace &&
            searchController.text.isEmpty &&
            onSourceRef.value) {
          desktopFilterMenusOpen.value = 0;
          onSourceTab.value = false;
          return false;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          // A filter menu is open: Esc is its to close, not the panel's.
          if (desktopFilterMenusOpen.value > 0) return false;
          if (searchController.text.isNotEmpty) {
            searchController.clear();
          } else {
            ref.read(searchPageProvider.notifier).setOpen(false);
          }
          return true;
        }
        return false;
      }

      HardwareKeyboard.instance.addHandler(handler);
      return () => HardwareKeyboard.instance.removeHandler(handler);
    }, const []);

    final colors = context.theme.colors;

    return Stack(
      children: [
        Positioned.fill(
          child: SearchBackdrop(
            onTap: () {
              ref.read(searchPageProvider.notifier).setOpen(false);
            },
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 760,
              minWidth: 500,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: GlassPanel(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      // Hug content (up to the 80% cap): max size stretched
                      // the panel with an empty band under short content.
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (source != null)
                          _ScopeTabs(
                            source: source,
                            onSource: onSourceTab.value,
                            onChange: (v) {
                              // The filter panel (and any open menu) goes.
                              desktopFilterMenusOpen.value = 0;
                              onSourceTab.value = v;
                            },
                            onRefresh: () => ref.invalidate(
                              fetchExtensionSearchLatestProvider.call(
                                source.packageName,
                                1,
                                query: ref
                                    .read(searchPageSingleProviderProvider)
                                    .query,
                                filter: ref
                                    .read(searchPageSingleProviderProvider)
                                    .appliedFilter,
                              ),
                            ),
                          ),
                        GlobalSearchBar(
                          autofocus: true,
                          focusNode: fieldFocus,
                          controller: searchController,
                          query: fieldQuery,
                          onQuerySubmitted: (value) => singleMeta == null
                              ? _submit(context, ref, value)
                              : _submitSingle(context, ref, value, singleMeta),
                          selectedType: state.selectedType,
                          onSelectedTypeChanged: (type) => ref
                              .read(searchPageProvider.notifier)
                              .setSelectedType(type),
                          pinnedScope: state.pinnedScope,
                          pinnedCount: state.pinnedExtensions.length,
                          onPinnedScopeChanged: (value) => ref
                              .read(searchPageProvider.notifier)
                              .setPinnedScope(value),
                          extensionContext: singleMeta,
                          hint: singleMeta == null
                              ? 'search.scope_all'.i18n
                              : 'search.scope_source'.i18n.replaceAll(
                                  '{name}',
                                  singleMeta.name,
                                ),
                        ),
                        Container(height: 1, color: colors.border),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: singleMeta == null
                                ? const EdgeInsets.all(16)
                                : const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            child: singleMeta == null
                                ? GlobalSearchBody(
                                    controller: searchController,
                                    history: state.history,
                                    sources: _jumpSources(state),
                                    hasSources: state.metaData.any(
                                      (m) => sourceInScope(state, m),
                                    ),
                                    typeFiltered: state.contentTypeFiltered,
                                    typeLabel: switch (state.selectedType) {
                                      final type? => _typeName(type),
                                      null => null,
                                    },
                                    onBrowseExtensions: () {
                                      ref
                                          .read(searchPageProvider.notifier)
                                          .setOpen(false);
                                      context.go('/extension');
                                    },
                                    onShowAllTypes: () => ref
                                        .read(searchPageProvider.notifier)
                                        .setSelectedType(null),
                                    resolvePackage: (pkg) => state.metaData
                                        .where((m) => m.packageName == pkg)
                                        .firstOrNull,
                                    onSubmit: (value) =>
                                        _submit(context, ref, value),
                                    onOpenSource: (meta, query) =>
                                        _openSource(context, ref, meta, query),
                                    onRemoveRecent: ref
                                        .read(searchPageProvider.notifier)
                                        .removeHistory,
                                    onClearRecent: () => _clearHistory(ref),
                                    watched: library.watched,
                                    favorites: library.favorites,
                                    onOpenWatched: (h) => _openLibrary(
                                      context,
                                      ref,
                                      h.package,
                                      h.detailUrl,
                                    ),
                                    onOpenFavorite: (f) => _openLibrary(
                                      context,
                                      ref,
                                      f.package,
                                      f.url,
                                    ),
                                  )
                                : const DesktopFilterPanel(),
                          ),
                        ),
                        if (singleMeta != null)
                          _FilterFooter(onApply: () => _applyAndClose(ref))
                        else
                          const _GlobalFooter(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Publishes the staged filters (one catalogue + results fetch) and
  /// closes.
  static Future<void> _applyAndClose(WidgetRef ref) async {
    final notifier = ref.read(searchPageSingleProviderProvider.notifier);
    ref.read(searchPageProvider.notifier).setOpen(false);
    await notifier.applyFilters();
  }
}

/// The scope switch over the panel on a source page: that source (default)
/// or every source — forui tabs, same field below.
class _ScopeTabs extends StatelessWidget {
  const _ScopeTabs({
    required this.source,
    required this.onSource,
    required this.onChange,
    required this.onRefresh,
  });

  final ExtensionMeta source;
  final bool onSource;
  final ValueChanged<bool> onChange;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    Widget label(Widget icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        icon,
        Flexible(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    final hasIcon = source.icon?.isNotEmpty ?? false;
    final sourceIcon = hasIcon
        ? ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              MiruRequest.proxyUrl(source.icon!).toString(),
              width: 16,
              height: 16,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(FLucideIcons.puzzle, size: 16),
            ),
          )
        : const Icon(FLucideIcons.puzzle, size: 16);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 380,
            child: FTabs(
              control: .lifted(
                index: onSource ? 0 : 1,
                onChange: (i) => onChange(i == 0),
              ),
              children: [
                // The bar only: each tab's content is the panel body below
                // (it must hug and scroll inside the panel's height cap).
                FTabEntry(
                  label: label(sourceIcon, source.name),
                  child: const SizedBox.shrink(),
                ),
                FTabEntry(
                  label: label(
                    const Icon(FLucideIcons.globe, size: 16),
                    'search.scope_all'.i18n,
                  ),
                  child: const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (onSource)
            FTooltip(
              tipBuilder: (context, _) => Text('search.refresh_results'.i18n),
              child: FButton.icon(
                variant: .ghost,
                semanticsLabel: 'search.refresh_results'.i18n,
                onPress: onRefresh,
                child: Icon(FLucideIcons.refreshCcw, color: colors.foreground),
              ),
            ),
        ],
      ),
    );
  }
}

/// Filter keys whose draft differs from what the results use: the applied
/// selection, or the source's defaults before anything was applied.
@visibleForTesting
List<String> pendingFilterKeys(SingleSearchPageState state) {
  final applied = state.appliedFilter;
  return [
    for (final key in state.filterOrder)
      if (state.filter[key] case final filter?)
        if (!setEquals(
          (state.selected[key] ?? const <String>[]).toSet(),
          (applied == null
                  ? defaultFilterSelection(filter)
                  : applied.selections[key]?.values ?? const <String>[])
              .toSet(),
        ))
          key,
  ];
}

/// Source-tab footer: pending-change status, Reset all, Apply (primary,
/// enabled only with something to apply).
class _FilterFooter extends HookConsumerWidget {
  const _FilterFooter({required this.onApply});
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageSingleProviderProvider);
    final notifier = ref.read(searchPageSingleProviderProvider.notifier);
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    final pending = pendingFilterKeys(state).length;
    final nonDefault = [
      for (final key in state.filterOrder)
        if (state.filter[key] != null &&
            !filterValueIsDefault(
              state.filter[key]!,
              state.selected[key] ?? const [],
            ))
          key,
    ].length;

    final status = pending > 0
        ? 'search.filters_pending'.i18n.replaceAll('{count}', '$pending')
        : nonDefault > 0
        ? 'search.filters_active'.i18n.replaceAll('{count}', '$nonDefault')
        : 'search.filters_none'.i18n;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          if (pending > 0) ...[
            Icon(FLucideIcons.circleDot, size: 14, color: colors.primary),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.sm.copyWith(
                color: pending > 0 ? colors.foreground : colors.mutedForeground,
              ),
            ),
          ),
          FButton(
            size: .sm,
            variant: .ghost,
            onPress: nonDefault > 0 ? notifier.clearFiltersToDefault : null,
            child: Text('search.filters_reset_all'.i18n),
          ),
          const SizedBox(width: 8),
          FButton(
            size: .sm,
            onPress: pending > 0 ? onApply : null,
            child: Text('extension.apply'.i18n),
          ),
        ],
      ),
    );
  }
}

/// Global-mode body: recent searches (narrowed by what is typed) and the
/// sources you use, each opening with the typed text. Empty state when
/// there is neither. Plain widget: data in, intents out.
class GlobalSearchBody extends HookWidget {
  const GlobalSearchBody({
    super.key,
    required this.controller,
    required this.history,
    required this.sources,
    required this.onSubmit,
    required this.onOpenSource,
    required this.onRemoveRecent,
    required this.onClearRecent,
    this.resolvePackage,
    this.watched = const [],
    this.favorites = const [],
    this.onOpenWatched,
    this.onOpenFavorite,
    this.hasSources = true,
    this.typeFiltered = false,
    this.typeLabel,
    this.onBrowseExtensions,
    this.onShowAllTypes,
  });

  final TextEditingController controller;

  /// Newest first.
  final List<String> history;

  /// Sources the user opened recently, newest first.
  final List<ExtensionMeta> sources;
  final ValueChanged<String> onSubmit;
  final void Function(ExtensionMeta meta, String query) onOpenSource;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;

  /// Names legacy `pkg:<name>` history entries.
  final ExtensionMeta? Function(String packageName)? resolvePackage;

  /// One entry per series, newest first; matched only while typing.
  final List<History> watched;

  /// Matched only while typing.
  final List<Favorite> favorites;
  final ValueChanged<History>? onOpenWatched;
  final ValueChanged<Favorite>? onOpenFavorite;

  /// Any installed, visible source of the selected type. False → the
  /// panel can't search anything: it says why and where to fix it.
  final bool hasSources;

  /// The type row narrows below All; [typeLabel] names the one type.
  final bool typeFiltered;
  final String? typeLabel;
  final VoidCallback? onBrowseExtensions;
  final VoidCallback? onShowAllTypes;

  static const maxRecent = 6;

  /// Two rows of three at the panel's width.
  static const maxSources = 6;

  /// Library matches per section: a peek, not a results page.
  static const maxLibrary = 4;

  @override
  Widget build(BuildContext context) {
    final typed = useValueListenable(controller).text.trim();

    // Typed text narrows the list; an exact repeat is what Enter already does.
    final needle = typed.toLowerCase();
    final recent = [
      for (final h in history)
        if (needle.isEmpty ||
            (h.toLowerCase().contains(needle) && h.toLowerCase() != needle))
          h,
    ].take(maxRecent).toList();

    if (!hasSources) {
      return _NoSources(
        typeFiltered: typeFiltered,
        typeLabel: typeLabel,
        onBrowse: onBrowseExtensions,
        onShowAllTypes: onShowAllTypes,
      );
    }

    final watchedHits = needle.isEmpty
        ? const <History>[]
        : matchLibrary(watched, needle, title: (h) => h.title);
    final favoriteHits = needle.isEmpty
        ? const <Favorite>[]
        : matchLibrary(favorites, needle, title: (f) => f.title);

    if (recent.isEmpty &&
        sources.isEmpty &&
        watchedHits.isEmpty &&
        favoriteHits.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 20,
      children: [
        if (recent.isNotEmpty)
          _Section(
            title: needle.isEmpty
                ? 'extension.recent_searches'.i18n
                : 'search.recent_matching'.i18n,
            action: needle.isEmpty
                ? FButton(
                    variant: .ghost,
                    size: .xs,
                    mainAxisSize: .min,
                    onPress: onClearRecent,
                    child: Text('extension.clear'.i18n),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final q in recent)
                  _RecentRow(
                    key: ValueKey(q),
                    query: q,
                    highlight: needle,
                    source: switch (_pkgOf(q)) {
                      final pkg? => resolvePackage?.call(pkg),
                      null => null,
                    },
                    onPress: () => onSubmit(q),
                    onRemove: () => onRemoveRecent(q),
                  ),
              ],
            ),
          ),
        if (sources.isNotEmpty)
          _Section(
            title: needle.isEmpty
                ? 'search.sources_jump'.i18n
                : 'search.sources_search_in'.i18n.replaceAll('{query}', typed),
            child: LayoutBuilder(
              builder: (context, c) {
                // 3 across at the panel's width, 2 when narrow.
                final cols = c.maxWidth >= 560 ? 3 : 2;
                const gap = 8.0;
                final w = (c.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final m in sources)
                      SizedBox(
                        width: w,
                        child: _SourceTile(
                          meta: m,
                          onPress: () => onOpenSource(m, typed),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        if (watchedHits.isNotEmpty)
          _Section(
            title: 'search.library_history'.i18n,
            action: _MatchCount(
              shown: watchedHits.length.clamp(0, maxLibrary),
              total: watchedHits.length,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final h in watchedHits.take(maxLibrary))
                  _LibraryRow(
                    key: ValueKey(('h', h.package, h.detailUrl)),
                    title: h.title,
                    highlight: needle,
                    cover: h.cover,
                    type: h.extensionType,
                    source: resolvePackage?.call(h.package),
                    detail: h.episodeTitle.isEmpty
                        ? null
                        : 'search.resume_at'.i18n.replaceAll(
                            '{episode}',
                            h.episodeTitle,
                          ),
                    onPress: onOpenWatched == null
                        ? null
                        : () => onOpenWatched!(h),
                  ),
              ],
            ),
          ),
        if (favoriteHits.isNotEmpty)
          _Section(
            title: 'search.library_favorites'.i18n,
            action: _MatchCount(
              shown: favoriteHits.length.clamp(0, maxLibrary),
              total: favoriteHits.length,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final f in favoriteHits.take(maxLibrary))
                  _LibraryRow(
                    key: ValueKey(('f', f.package, f.url)),
                    title: f.title,
                    highlight: needle,
                    cover: f.cover,
                    type: _typeOf(f.type),
                    source: resolvePackage?.call(f.package),
                    onPress: onOpenFavorite == null
                        ? null
                        : () => onOpenFavorite!(f),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static ExtensionType _typeOf(String raw) => ExtensionType.values.firstWhere(
    (e) => e.name == raw || e.toString() == raw,
    orElse: () => ExtensionType.all,
  );

  /// Legacy `pkg:<name> ` entries (written by older builds).
  static String? _pkgOf(String q) =>
      RegExp(r'^pkg:(\S+)\s*$').firstMatch(q)?.group(1);
}

/// Whether [meta] belongs in the all-sources panel: not hidden, and of a
/// selected media type (every type when the row is on All).
@visibleForTesting
bool sourceInScope(SearchPageState state, ExtensionMeta meta) =>
    !state.hiddenExtensions.contains(meta.packageName) &&
    (!state.contentTypeFiltered || state.contentTypes.contains(meta.type));

/// Title matches for [needle] (lower-case), best first: titles starting
/// with it, then word starts, then anywhere — input order (recency) kept
/// within each tier. All matches returned; callers show a few.
@visibleForTesting
List<T> matchLibrary<T>(
  Iterable<T> items,
  String needle, {
  required String Function(T) title,
}) {
  if (needle.isEmpty) return const [];
  final tiers = [<T>[], <T>[], <T>[]];
  for (final item in items) {
    final t = title(item).toLowerCase();
    final at = t.indexOf(needle);
    if (at < 0) continue;
    final wordStart =
        at > 0 && !RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(t[at - 1]);
    tiers[at == 0 ? 0 : (wordStart ? 1 : 2)].add(item);
  }
  return [for (final tier in tiers) ...tier];
}

/// "4 of 12" beside a capped section; nothing when all are shown.
class _MatchCount extends StatelessWidget {
  const _MatchCount({required this.shown, required this.total});

  final int shown;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (total <= shown) return const SizedBox.shrink();
    final t = context.theme;
    return Text(
      'search.matches_of'.i18n
          .replaceAll('{shown}', '$shown')
          .replaceAll('{total}', '$total'),
      style: t.typography.body.xs.copyWith(
        color: t.colors.mutedForeground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// A title from the library: 2:3 cover, title (match bold), source icon +
/// name · detail. 52px row, hover fill, arrow on hover/focus.
class _LibraryRow extends StatelessWidget {
  const _LibraryRow({
    super.key,
    required this.title,
    required this.highlight,
    required this.type,
    required this.onPress,
    this.cover,
    this.source,
    this.detail,
  });

  final String title;
  final String highlight;
  final String? cover;
  final ExtensionType type;
  final ExtensionMeta? source;
  final String? detail;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final muted = t.typography.body.xs.copyWith(
      color: t.colors.mutedForeground,
    );
    final placeholder = Container(
      color: t.colors.muted,
      alignment: Alignment.center,
      child: Icon(
        extensionTypeIcon(type),
        size: 14,
        color: t.colors.mutedForeground,
      ),
    );
    return FTappable(
      behavior: HitTestBehavior.opaque,
      onPress: onPress,
      semanticsLabel: title,
      builder: (context, states, _) {
        final active =
            states.contains(FTappableVariant.hovered) ||
            states.contains(FTappableVariant.focused);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: active ? t.colors.secondary : null,
            borderRadius: t.style.borderRadius.md,
          ),
          child: Row(
            spacing: 12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 28,
                  height: 40,
                  child: cover == null || cover!.isEmpty
                      ? placeholder
                      : ImageWidget(
                          imageUrl: cover,
                          width: 28,
                          height: 40,
                          fit: BoxFit.cover,
                          borderRadius: 0,
                          errChild: placeholder,
                          loadingChild: placeholder,
                        ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    _Highlighted(text: title, needle: highlight),
                    Row(
                      spacing: 6,
                      children: [
                        if (source case final m?) ...[
                          ExtensionIcon(meta: m, size: 12),
                          Flexible(
                            child: Text(
                              detail == null ? m.name : '${m.name} · $detail',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: muted,
                            ),
                          ),
                        ] else if (detail != null)
                          Flexible(
                            child: Text(
                              detail!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: muted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: active ? 1 : 0,
                child: Icon(
                  FLucideIcons.arrowRight,
                  size: 16,
                  color: t.colors.mutedForeground,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Section label (body.xs, muted) with an optional trailing action.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        // Min, not fixed: the xs action button is taller than the label.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 24),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.typography.body.xs.copyWith(
                    color: t.colors.mutedForeground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// One recent search: 36px row, hover fill, match in bold, remove on
/// hover/focus (its slot always reserved, so the text never reflows).
class _RecentRow extends StatelessWidget {
  const _RecentRow({
    super.key,
    required this.query,
    required this.highlight,
    required this.onPress,
    required this.onRemove,
    this.source,
  });

  final String query;
  final String highlight;
  final ExtensionMeta? source;
  final VoidCallback onPress;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return FTappable(
      behavior: HitTestBehavior.opaque,
      onPress: onPress,
      builder: (context, states, _) {
        final active =
            states.contains(FTappableVariant.hovered) ||
            states.contains(FTappableVariant.focused);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 36,
          padding: const EdgeInsets.only(left: 8, right: 4),
          decoration: BoxDecoration(
            color: active ? t.colors.secondary : null,
            borderRadius: t.style.borderRadius.md,
          ),
          child: Row(
            spacing: 10,
            children: [
              if (source case final m?)
                ExtensionIcon(meta: m, size: 16)
              else
                Icon(
                  FLucideIcons.history,
                  size: 16,
                  color: t.colors.mutedForeground,
                ),
              Expanded(
                child: source == null
                    ? _Highlighted(text: query, needle: highlight)
                    : Text(
                        source!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.typography.body.sm,
                      ),
              ),
              SizedBox.square(
                dimension: 28,
                child: active
                    ? FTooltip(
                        tipBuilder: (_, _) => Text('search.remove_recent'.i18n),
                        child: FButton.icon(
                          variant: .ghost,
                          size: .xs,
                          onPress: onRemove,
                          child: const Icon(FLucideIcons.x),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// [text] with the first case-insensitive [needle] match in bold.
class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.text, required this.needle});

  final String text;
  final String needle;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final base = t.typography.body.sm.copyWith(color: t.colors.foreground);
    final at = needle.isEmpty ? -1 : text.toLowerCase().indexOf(needle);
    return Text.rich(
      at < 0
          ? TextSpan(text: text)
          : TextSpan(
              children: [
                TextSpan(text: text.substring(0, at)),
                TextSpan(
                  text: text.substring(at, at + needle.length),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: text.substring(at + needle.length)),
              ],
            ),
      style: base,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A source you use: real icon, name, media type; outline card with hover.
class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.meta, required this.onPress});

  final ExtensionMeta meta;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return FTappable(
      onPress: onPress,
      semanticsLabel: meta.name,
      builder: (context, states, _) {
        final active =
            states.contains(FTappableVariant.hovered) ||
            states.contains(FTappableVariant.focused);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? t.colors.secondary : t.colors.background,
            border: Border.all(
              color: active ? t.colors.mutedForeground : t.colors.border,
            ),
            borderRadius: t.style.borderRadius.md,
          ),
          child: Row(
            spacing: 10,
            children: [
              ExtensionIcon(meta: meta, size: 28),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _typeLabel(meta.type),
                      maxLines: 1,
                      style: t.typography.body.xs.copyWith(
                        color: t.colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              if (meta.nsfw)
                FBadge(
                  variant: .destructive,
                  child: Text('extension.nsfw'.i18n),
                ),
            ],
          ),
        );
      },
    );
  }

  static String _typeLabel(ExtensionType type) => switch (type) {
    ExtensionType.bangumi => 'media.video'.i18n,
    ExtensionType.manga => 'media.manga'.i18n,
    ExtensionType.fikushon => 'media.novel'.i18n,
    _ => 'common.all'.i18n,
  };
}

/// Nothing to search: no source installed (or none of the selected type).
/// Says why and links where to fix it.
class _NoSources extends StatelessWidget {
  const _NoSources({
    required this.typeFiltered,
    this.typeLabel,
    this.onBrowse,
    this.onShowAllTypes,
  });

  final bool typeFiltered;
  final String? typeLabel;
  final VoidCallback? onBrowse;
  final VoidCallback? onShowAllTypes;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final byType = typeFiltered && typeLabel != null;
    String sub(String key) => key.i18n.replaceAll('{type}', typeLabel ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: t.colors.muted,
              shape: BoxShape.circle,
            ),
            child: Icon(
              FLucideIcons.puzzle,
              size: 22,
              color: t.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            byType
                ? sub('search.no_type_sources_title')
                : 'search.no_sources_title'.i18n,
            textAlign: TextAlign.center,
            style: t.typography.body.md.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              byType
                  ? sub('search.no_type_sources_body')
                  : 'search.no_sources_body'.i18n,
              textAlign: TextAlign.center,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (typeFiltered)
                FButton(
                  variant: .outline,
                  size: .sm,
                  mainAxisSize: .min,
                  onPress: onShowAllTypes,
                  child: Text('search.show_all_types'.i18n),
                ),
              FButton(
                variant: typeFiltered ? .secondary : .primary,
                size: .sm,
                mainAxisSize: .min,
                prefix: const Icon(FLucideIcons.puzzle),
                onPress: onBrowse,
                child: Text('search.no_sources_action'.i18n),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Global-mode footer: the keys that matter, right-aligned.
class _GlobalFooter extends StatelessWidget {
  const _GlobalFooter();

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final muted = t.typography.body.xs.copyWith(
      color: t.colors.mutedForeground,
    );
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.colors.border)),
      ),
      child: Row(
        spacing: 6,
        children: [
          const Spacer(),
          const _KbdChip(label: '↵'),
          Text('search.key_search'.i18n, style: muted),
          const SizedBox(width: 6),
          const _KbdChip(label: 'Esc'),
          Text('search.key_close'.i18n, style: muted),
        ],
      ),
    );
  }
}
