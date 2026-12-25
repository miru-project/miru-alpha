import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_search_bar.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart'
    show FilterToggleButton;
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
    final filtering = ref.watch(
      favoritePageProvider.select(
        (s) =>
            s.selectedTypes.isNotEmpty ||
            s.query.trim().isNotEmpty ||
            s.selectedFavoriteGroups.isNotEmpty,
      ),
    );
    final sort = useState(FavoriteSort.recent);
    final items = useMemoized(() => sortFavorites(filtered, sort.value), [
      filtered,
      sort.value,
    ]);

    return MiruScaffold.desktop(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(total: all.length),
                  const SizedBox(height: 16),
                  _Toolbar(
                    sort: sort.value,
                    onSort: (v) => sort.value = v,
                    status: filtering
                        ? _FilterStatus(shown: items.length, total: all.length)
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
              child: _Empty(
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
              child: _Empty(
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

/// Clears type, keyword and tag filters.
void clearFavoriteFilters(WidgetRef ref) {
  ref.read(favoritePageProvider.notifier)
    ..filterWithType({})
    ..filterWithKeyword('')
    ..filterFavoriteGroups(const []);
}

String _countLabel(int n) => n == 1
    ? 'favorite.count_one'.i18n
    : 'favorite.count'.i18n.replaceAll('{count}', '$n');

/// Title + total, media type as tabs in the upper right.
class _Header extends ConsumerWidget {
  const _Header({required this.total});

  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final selected = ref.watch(
      favoritePageProvider.select((s) => s.selectedTypes),
    );
    final types = [
      (null, 'common.all', FLucideIcons.layers),
      (ExtensionType.bangumi, 'media.video', FLucideIcons.play),
      (ExtensionType.manga, 'media.manga', FLucideIcons.bookOpen),
      (ExtensionType.fikushon, 'media.novel', FLucideIcons.bookMarked),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'favorite.name'.i18n,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _countLabel(total),
            style: t.typography.body.sm.copyWith(
              color: t.colors.mutedForeground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const Spacer(),
        // Upper-right type tabs (forui FTabs, bar only — the grid below is
        // every tab's content).
        SizedBox(
          width: 460,
          child: FTabs(
            control: .lifted(
              index: switch (selected.length) {
                1 =>
                  types
                      .indexWhere((e) => e.$1 == selected.first)
                      .clamp(0, types.length - 1),
                _ => 0,
              },
              onChange: (i) => ref
                  .read(favoritePageProvider.notifier)
                  .filterWithType(types[i].$1 == null ? {} : {types[i].$1!}),
            ),
            children: [
              for (final (_, key, icon) in types)
                FTabEntry(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Icon(icon, size: 14),
                      Flexible(
                        child: Text(
                          key.i18n,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  child: const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ],
    );
  }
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

/// Tag-name field: creates on Enter, says why when it can't.
/// Inline "New tag": creates on submit, reports a taken name in place.
class FavoriteNewTagField extends HookConsumerWidget {
  const FavoriteNewTagField({
    super.key,
    required this.onDone,
    this.onCreated,
    this.autofocus = true,
  });

  final VoidCallback onDone;
  final ValueChanged<String>? onCreated;

  /// On in the popover (it exists to type a name); off in the tags dialog,
  /// where the checkboxes come first.
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = useTextEditingController();
    final error = useState<String?>(null);
    Future<void> create() async {
      final name = text.text.trim();
      final result = await ref
          .read(favoritePageProvider.notifier)
          .createFavoriteGroup(name);
      switch (result) {
        case FavoriteGroupCreate.created:
          onCreated?.call(name);
          text.clear();
          error.value = null;
          onDone();
        case FavoriteGroupCreate.exists:
          error.value = 'favorite.name_exists'.i18n;
        case FavoriteGroupCreate.failed:
          error.value = 'favorite.add_group_failed'.i18n;
        case FavoriteGroupCreate.empty:
          break;
      }
    }

    return FTextField(
      autofocus: autofocus,
      size: .sm,
      hint: autofocus ? 'favorite.new_tag_hint'.i18n : 'favorite.new_tag'.i18n,
      prefixBuilder: autofocus
          ? null
          : (context, style, variants) => Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Icon(
                FLucideIcons.plus,
                size: 14,
                color: context.theme.colors.mutedForeground,
              ),
            ),
      control: .managed(controller: text, onChange: (_) => error.value = null),
      error: switch (error.value) {
        final e? => Text(e),
        null => null,
      },
      onSubmit: (_) => create(),
      suffixBuilder: (context, style, variants) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: FButton.icon(
          variant: .ghost,
          size: .xs,
          onPress: create,
          child: const Icon(FLucideIcons.cornerDownLeft),
        ),
      ),
    );
  }
}

/// "5 of 12 titles · Clear filters" while anything narrows the grid.
class _FilterStatus extends ConsumerWidget {
  const _FilterStatus({required this.shown, required this.total});

  final int shown;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    return Row(
      children: [
        Text(
          'favorite.showing'.i18n
              .replaceAll('{shown}', '$shown')
              .replaceAll('{total}', _countLabel(total)),
          style: t.typography.body.sm.copyWith(
            color: t.colors.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        FButton(
          variant: .ghost,
          size: .xs,
          mainAxisSize: .min,
          prefix: const Icon(FLucideIcons.x),
          onPress: () => clearFavoriteFilters(ref),
          child: Text('favorite.clear_filters'.i18n),
        ),
      ],
    );
  }
}

/// Zero state: icon, what's missing, one next step.
class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: t.colors.muted,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: t.colors.mutedForeground),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: t.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: t.typography.body.sm.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FButton(
              size: .sm,
              mainAxisSize: .min,
              onPress: onAction,
              child: Text(action),
            ),
          ],
        ),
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
          favoritePageProvider.select((s) => s.selectedTypes.length != 1),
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
                              errChild: _NoCover(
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
                                child: _CoverMenuButton(onPress: menu.toggle),
                              ),
                            ),
                          ),
                          if (anilist case final a? when a.total > 0)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Tooltip(
                                message: a.progressLabel,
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
                      _SourceLine(meta: meta),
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

/// Designed stand-in for a missing cover: type glyph and title, centred
/// (the corners stay free for the badges and the actions button).
class _NoCover extends StatelessWidget {
  const _NoCover({required this.title, required this.type});

  final String title;
  final ExtensionType type;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.colors.secondary, t.colors.muted],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(
              extensionTypeIcon(type),
              size: 28,
              color: t.colors.mutedForeground,
            ),
            Text(
              title,
              maxLines: 3,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Source icon + name; says so when the source is gone (can't open).
class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.meta});

  final ExtensionMeta? meta;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final style = t.typography.body.xs.copyWith(
      color: meta == null ? t.colors.destructive : t.colors.mutedForeground,
    );
    return Row(
      spacing: 6,
      children: [
        if (meta case final m?)
          ExtensionIcon(meta: m, size: 14)
        else
          Icon(FLucideIcons.circleAlert, size: 13, color: style.color),
        Expanded(
          child: Text(
            meta?.name ?? 'favorite.source_missing'.i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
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

/// 28px "⋯" over the cover; dark so it reads on any art.
class _CoverMenuButton extends StatelessWidget {
  const _CoverMenuButton({required this.onPress});

  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'favorite.more_actions'.i18n,
      child: FTappable(
        onPress: onPress,
        semanticsLabel: 'favorite.more_actions'.i18n,
        builder: (context, states, _) => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.black.withValues(
              alpha: states.contains(FTappableVariant.hovered) ? 0.85 : 0.66,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            FLucideIcons.ellipsis,
            size: 16,
            color: Colors.white,
          ),
        ),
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
