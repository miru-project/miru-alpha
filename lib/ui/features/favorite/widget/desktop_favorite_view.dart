import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_search_bar.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart'
    show FilterToggleButton;
import 'package:miru_alpha/ui/features/favorite/widget/favorite_new_tag_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Desktop order of the favorites grid. Session-only (hook state).
enum FavoriteSort { recent, oldest, title }

/// [items] in [sort] order; the input is not mutated.
@visibleForTesting
List<Favorite> sortFavorites(List<Favorite> items, FavoriteSort sort) {
  final out = [...items];
  switch (sort) {
    case FavoriteSort.recent:
      out.sort((a, b) => b.date.compareTo(a.date));
    case FavoriteSort.oldest:
      out.sort((a, b) => a.date.compareTo(b.date));
    case FavoriteSort.title:
      out.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
  }
  return out;
}

/// Desktop favorites: header (title, count, type), toolbar (filter, sort,
/// match mode), tag row, then a cover grid. Every filter's state stays on
/// screen, with the "N of M" count and one Clear.
class FavoriteDesktopView extends HookConsumerWidget {
  const FavoriteDesktopView({
    super.key,
    required this.onOpen,
    required this.onRemove,
  });

  final void Function(BuildContext context, Favorite favorite) onOpen;
  final void Function(BuildContext context, Favorite favorite) onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(favoritePageProvider.select((s) => s.favorites));
    final filtered = ref.watch(
      favoritePageProvider.select((s) => s.filteredFavorites),
    );
    final type = ref.watch(homeDashboardProvider.select((s) => s.type));
    final narrowed = ref.watch(
      favoritePageProvider.select(
        (s) =>
            s.selectedTypes.isNotEmpty ||
            s.query.trim().isNotEmpty ||
            s.selectedFavoriteGroups.isNotEmpty,
      ),
    );
    final filtering = narrowed || type != ExtensionType.all;
    // Picked while the window was phone-narrow: the top bar can't show it.
    useEffect(() {
      Future.microtask(() {
        if (!context.mounted) return;
        if (ref.read(favoritePageProvider).selectedTypes.isEmpty) return;
        ref.read(favoritePageProvider.notifier).setTypeFilter(null);
      });
      return null;
    }, const []);
    final sort = useState(FavoriteSort.recent);
    final items = useMemoized(
      () => sortFavorites([
        for (final f in filtered)
          if (type == ExtensionType.all ||
              stringToExtensionType(f.type) == type)
            f,
      ], sort.value),
      [filtered, type, sort.value],
    );

    return MiruScaffold.desktop(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DesktopLibraryHeader(
                    title: 'favorite.name'.i18n,
                    count: titleCountLabel(all.length),
                  ),
                  const SizedBox(height: 16),
                  _Toolbar(
                    sort: sort.value,
                    onSort: (v) => sort.value = v,
                    status: filtering
                        ? DesktopFilterStatus(
                            shown: items.length,
                            total: titleCountLabel(all.length),
                            onClear: () => clearFavoriteFilters(ref),
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  const _TagRow(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (all.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: DesktopLibraryEmpty(
                icon: FLucideIcons.heart,
                title: 'favorite.empty_title'.i18n,
                body: 'favorite.empty_body'.i18n,
                action: 'favorite.empty_action'.i18n,
                onAction: () => context.go('/search'),
              ),
            )
          else if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: DesktopLibraryEmpty(
                icon: FLucideIcons.listFilter,
                title: 'favorite.no_match_title'.i18n,
                body: 'favorite.no_match_body'.i18n,
                action: 'favorite.clear_filters'.i18n,
                onAction: () => clearFavoriteFilters(ref),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverLayoutBuilder(
                builder: (context, c) {
                  // Columns from a 168px floor, so covers stay ~170–200px
                  // wide at any window size.
                  const gap = 16.0;
                  const minTile = 168.0;
                  final w = c.crossAxisExtent;
                  final cols = math.max(
                    2,
                    ((w + gap) / (minTile + gap)).floor(),
                  );
                  final tileW = (w - gap * (cols - 1)) / cols;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: 24,
                      mainAxisExtent:
                          tileW * 1.5 +
                          FavoriteDesktopTile.textBlockHeight(context),
                    ),
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final f = items[i];
                      return FavoriteDesktopTile(
                        key: ValueKey((f.package, f.url)),
                        favorite: f,
                        onOpen: () => onOpen(context, f),
                        onRemove: () => onRemove(context, f),
                      );
                    }, childCount: items.length),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Clears type (the top bar's too), keyword and tag filters.
void clearFavoriteFilters(WidgetRef ref) {
  ref.read(homeDashboardProvider.notifier).setType(ExtensionType.all);
  ref.read(favoritePageProvider.notifier)
    ..filterWithType({})
    ..filterWithKeyword('')
    ..filterFavoriteGroups(const []);
}

/// Filter field and sort; on the right the filter status and (with 2+
/// tags on) whether tags match any/all.
class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.sort, required this.onSort, this.status});

  final FavoriteSort sort;
  final ValueChanged<FavoriteSort> onSort;

  /// "N of M · Clear filters" while anything narrows the grid.
  final Widget? status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final tagCount = ref.watch(
      favoritePageProvider.select((s) => s.selectedFavoriteGroups.length),
    );
    final mode = ref.watch(favoritePageProvider.select((s) => s.filterMode));
    final notifier = ref.read(favoritePageProvider.notifier);
    return Row(
      children: [
        const SizedBox(width: 320, child: DesktopFavoriteSearchBar()),
        const SizedBox(width: 8),
        SizedBox(
          width: 180,
          child: FSelect<FavoriteSort>(
            items: {
              'favorite.sort_recent'.i18n: FavoriteSort.recent,
              'favorite.sort_oldest'.i18n: FavoriteSort.oldest,
              'favorite.sort_title'.i18n: FavoriteSort.title,
            },
            control: .lifted(
              value: sort,
              onChange: (v) {
                if (v != null) onSort(v);
              },
            ),
            size: .sm,
            prefixBuilder: (context, style, variants) => Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Icon(
                FLucideIcons.arrowUpDown,
                size: 14,
                color: t.colors.mutedForeground,
              ),
            ),
          ),
        ),
        const Spacer(),
        ?status,
        if (tagCount >= 2) ...[
          const SizedBox(width: 16),
          Text(
            'favorite.match'.i18n,
            style: t.typography.body.sm.copyWith(
              color: t.colors.mutedForeground,
            ),
          ),
          const SizedBox(width: 8),
          FilterToggleButton(
            label: 'favorite.match_any'.i18n,
            selected: mode == FavoriteFilterMode.or,
            onPress: () => notifier.setFilterMode(FavoriteFilterMode.or),
          ),
          const SizedBox(width: 6),
          FilterToggleButton(
            label: 'favorite.match_all'.i18n,
            selected: mode == FavoriteFilterMode.and,
            onPress: () => notifier.setFilterMode(FavoriteFilterMode.and),
          ),
        ],
      ],
    );
  }
}

/// Every tag as a toggle with its count (wraps; nothing hidden), then
/// "New tag". Right-click a tag to delete it (undoable).
class _TagRow extends ConsumerWidget {
  const _TagRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final selected = ref.watch(
      favoritePageProvider.select(
        (s) => {
          for (final g in s.selectedFavoriteGroups) favoriteGroupKey(g.name),
        },
      ),
    );
    // The user's drag order, as in the sidebar and the tag sheet.
    final sorted = groups;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 48,
          height: 32,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'favorite.tags'.i18n,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final g in sorted)
                _TagButton(
                  group: g,
                  selected: selected.contains(favoriteGroupKey(g.name)),
                ),
              const _NewTagButton(),
            ],
          ),
        ),
      ],
    );
  }
}

class _TagButton extends ConsumerWidget {
  const _TagButton({required this.group, required this.selected});

  final FavoriteGroup group;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final notifier = ref.read(favoritePageProvider.notifier);
    return FPopoverMenu.tiles(
      menu: [
        FTileGroup(
          children: [
            FTile(
              prefix: Icon(FLucideIcons.trash2, color: t.colors.destructive),
              title: Text(
                'favorite.delete_tag'.i18n,
                style: TextStyle(color: t.colors.destructive),
              ),
              onPress: () {
                notifier.deleteGroupDeferred(group);
                showUndoToast(
                  title: 'favorite.group_deleted'.i18n.replaceAll(
                    '{name}',
                    group.name,
                  ),
                  icon: FLucideIcons.trash2,
                  duration: kFavoriteGroupUndoWindow,
                  onUndo: () => notifier.undoGroupDelete(group.name),
                );
              },
            ),
          ],
        ),
      ],
      builder: (context, controller, _) => GestureDetector(
        onSecondaryTap: controller.show,
        child: Semantics(
          selected: selected,
          child: FButton(
            variant: selected ? .secondary : .outline,
            size: .sm,
            mainAxisSize: .min,
            prefix: Icon(selected ? FLucideIcons.check : FLucideIcons.tag),
            onPress: () => notifier.toggleGroupName(group.name),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(group.name),
                const SizedBox(width: 6),
                Text(
                  '${group.favorites.length}',
                  style: TextStyle(
                    color: t.colors.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "+ New tag": a small popover with a field; Enter creates.
class _NewTagButton extends HookConsumerWidget {
  const _NewTagButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useFPopoverController();
    return FPopover(
      control: .managed(controller: controller),
      popoverBuilder: (context, popover) => SizedBox(
        width: 260,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FavoriteNewTagField(onDone: popover.hide),
        ),
      ),
      builder: (context, popover, _) => FButton(
        variant: .ghost,
        size: .sm,
        mainAxisSize: .min,
        prefix: const Icon(FLucideIcons.plus),
        onPress: popover.toggle,
        child: Text('favorite.new_tag'.i18n),
      ),
    );
  }
}

/// One favorite: 2:3 cover (hover lift, actions button, right-click menu),
/// title on two lines, source underneath. AniList progress as a bar on the
/// cover's foot, score as a badge.
class FavoriteDesktopTile extends HookConsumerWidget {
  const FavoriteDesktopTile({
    super.key,
    required this.favorite,
    required this.onOpen,
    required this.onRemove,
    this.showTypeBadge = true,
  });

  /// Media-type badge on the cover (a single-type list hides it anyway).
  final bool showTypeBadge;

  final Favorite favorite;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  /// Below-cover text block: gap + two title lines + source line.
  /// Grows with the text scale.
  static double textBlockHeight(BuildContext context) =>
      10 + MediaQuery.textScalerOf(context).scale(60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final type = stringToExtensionType(favorite.type);
    final meta = ref.watch(
      extensionPageProvider.select(
        (s) => s.metaData
            .where((m) => m.packageName == favorite.package)
            .firstOrNull,
      ),
    );
    final anilist = ref.watch(
      favoritePageProvider.select(
        (s) => s.anilistByTitle[normalizeTitle(favorite.title)],
      ),
    );
    // One media type showing: the per-cover type badge would repeat it.
    final showType =
        showTypeBadge &&
        ref.watch(
          homeDashboardProvider.select((s) => s.type == ExtensionType.all),
        );
    final menu = useFPopoverController();
    final menuOpen = useListenableSelector(
      menu,
      () => menu.status.isForwardOrCompleted,
    );

    return FPopoverMenu.tiles(
      control: .managed(controller: menu),
      menu: [
        FTileGroup(
          children: [
            FTile(
              prefix: const Icon(FLucideIcons.squareArrowOutUpRight),
              title: Text('favorite.open'.i18n),
              enabled: meta != null,
              onPress: () {
                menu.hide();
                onOpen();
              },
            ),
            FTile(
              prefix: const Icon(FLucideIcons.tags),
              title: Text('favorite.edit_tags'.i18n),
              onPress: () {
                menu.hide();
                showFavoriteTagsDialog(context, favorite);
              },
            ),
            FTile(
              prefix: meta == null
                  ? const Icon(FLucideIcons.puzzle)
                  : ExtensionIcon(meta: meta, size: 16),
              title: Text('favorite.go_to_source'.i18n),
              enabled: meta != null,
              onPress: () {
                menu.hide();
                context.push(
                  '/search/single',
                  extra: SearchPageParam(meta: meta!),
                );
              },
            ),
          ],
        ),
        FTileGroup(
          children: [
            FTile(
              prefix: Icon(FLucideIcons.heartOff, color: t.colors.destructive),
              title: Text(
                'common.remove_favorite'.i18n,
                style: TextStyle(color: t.colors.destructive),
              ),
              onPress: () {
                menu.hide();
                onRemove();
              },
            ),
          ],
        ),
      ],
      builder: (context, _, _) => GestureDetector(
        onSecondaryTap: menu.show,
        child: FTappable(
          onPress: meta == null ? null : onOpen,
          semanticsLabel: favorite.title,
          builder: (context, states, _) {
            final hovered =
                states.contains(FTappableVariant.hovered) ||
                states.contains(FTappableVariant.focused);
            final showActions = hovered || menuOpen;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      borderRadius: t.style.borderRadius.lg,
                      border: Border.all(
                        color: hovered
                            ? t.colors.mutedForeground
                            : t.colors.border,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: t.style.borderRadius.lg,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AnimatedScale(
                            duration: const Duration(milliseconds: 200),
                            scale: hovered ? 1.04 : 1,
                            child: ImageWidget(
                              imageUrl: favorite.cover,
                              fit: BoxFit.cover,
                              borderRadius: 0,
                              errChild: DesktopNoCover(
                                title: favorite.title,
                                type: type,
                              ),
                              loadingChild: ColoredBox(color: t.colors.muted),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Row(
                              spacing: 4,
                              children: [
                                if (showType && type != ExtensionType.all)
                                  _CoverBadge(
                                    icon: _typeIcon(type),
                                    label: _typeName(type),
                                  ),
                                if (anilist != null && anilist.score > 0)
                                  _CoverBadge(
                                    icon: FLucideIcons.star,
                                    label: '${anilist.score.round()}',
                                    iconColor: const Color(0xFFFBBF24),
                                  ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 120),
                              opacity: showActions ? 1 : 0,
                              child: IgnorePointer(
                                ignoring: !showActions,
                                child: DesktopCoverMenuButton(
                                  onPress: menu.toggle,
                                ),
                              ),
                            ),
                          ),
                          if (anilist case final a? when a.total > 0)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: FTooltip(
                                tipBuilder: (_, _) => Text(a.progressLabel),
                                child: _ProgressBar(
                                  value: (a.progress / a.total).clamp(0.0, 1.0),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: textBlockHeight(context) - 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        favorite.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.typography.body.sm.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                          color: hovered
                              ? t.colors.foreground
                              : t.colors.foreground.withValues(alpha: 0.92),
                        ),
                      ),
                      const Spacer(),
                      DesktopSourceLine(meta: meta),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static IconData _typeIcon(ExtensionType type) => extensionTypeIcon(type);

  static String _typeName(ExtensionType type) => switch (type) {
    ExtensionType.bangumi => 'media.video'.i18n,
    ExtensionType.manga => 'media.manga'.i18n,
    ExtensionType.fikushon => 'media.novel'.i18n,
    _ => 'common.all'.i18n,
  };
}

/// Dark pill over cover art (readable on any image).
class _CoverBadge extends StatelessWidget {
  const _CoverBadge({required this.icon, required this.label, this.iconColor});

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 11, color: iconColor ?? Colors.white),
          Text(
            label,
            style: context.theme.typography.body.xs.copyWith(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      color: Colors.black.withValues(alpha: 0.5),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value,
        child: Container(color: context.theme.colors.primary),
      ),
    );
  }
}

/// Which tags hold [favorite]: checkbox per tag, inline "New tag", Save.
Future<void> showFavoriteTagsDialog(BuildContext context, Favorite favorite) =>
    showMiruDialog<void>(
      context: context,
      title: Text(
        'favorite.tags_for'.i18n.replaceAll('{title}', favorite.title),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      body: _TagsDialogBody(favorite: favorite),
    );

class _TagsDialogBody extends HookConsumerWidget {
  const _TagsDialogBody({required this.favorite});

  final Favorite favorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final sorted = groups; // the user's order, as on the page
    bool holds(FavoriteGroup g) => g.favorites.any(
      (f) => f.package == favorite.package && f.url == favorite.url,
    );
    final initial = useMemoized(
      () => {
        for (final g in groups)
          if (holds(g)) favoriteGroupKey(g.name),
      },
    );
    final chosen = useState<Set<String>>(initial);
    final saving = useState(false);

    Future<void> save() async {
      saving.value = true;
      try {
        await ref.read(favoritePageProvider.notifier).setFavoriteGroups(
          favorite,
          {
            for (final g in groups)
              if (chosen.value.contains(favoriteGroupKey(g.name))) g.name,
          },
        );
        if (context.mounted) Navigator.of(context).pop();
        showSimpleToast('favorite.tags_saved'.i18n);
      } catch (_) {
        saving.value = false;
        showSimpleToast('favorite.tags_failed'.i18n);
      }
    }

    return SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'favorite.tags_none'.i18n,
                style: t.typography.body.sm.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    for (final g in sorted)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: FCheckbox(
                          label: Text(g.name),
                          value: chosen.value.contains(
                            favoriteGroupKey(g.name),
                          ),
                          onChange: (on) {
                            final k = favoriteGroupKey(g.name);
                            // Parenthesised: a bare `..remove` cascades on
                            // the whole conditional and undid every tick.
                            chosen.value = on
                                ? {...chosen.value, k}
                                : ({...chosen.value}..remove(k));
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          FavoriteNewTagField(
            autofocus: false,
            onDone: () {},
            // A tag made here is for this title: tick it.
            onCreated: (name) =>
                chosen.value = {...chosen.value, favoriteGroupKey(name)},
          ),
          const SizedBox(height: 20),
          // Wrap: long translations break the line instead of overflowing.
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              FButton(
                variant: .outline,
                size: .sm,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(),
                child: Text('common.cancel'.i18n),
              ),
              FButton(
                size: .sm,
                mainAxisSize: .min,
                onPress: saving.value || setEquals(chosen.value, initial)
                    ? null
                    : save,
                child: Text('common.save'.i18n),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
