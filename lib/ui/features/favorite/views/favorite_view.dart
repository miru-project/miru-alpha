import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/favorite_progress_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/media_type_tabs.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/ui/core/widget/swipe_reveal.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/provider/home/favorite_selection_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class FavoriteView extends ConsumerStatefulWidget {
  const FavoriteView({super.key, this.type});

  /// Optional type filter applied on load (e.g. `/home/favorite?type=media.manga`).
  final ExtensionType? type;

  @override
  ConsumerState<FavoriteView> createState() => _FavoriteViewState();
}

class _FavoriteViewState extends ConsumerState<FavoriteView> {
  /// The tile showing its swipe action.
  final _openTile = ValueNotifier<Object?>(null);

  @override
  void dispose() {
    _openTile.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _applyTypeFilter();
  }

  @override
  void didUpdateWidget(covariant FavoriteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-pushes of `/home/favorite?type=...` reuse this element because the
    // page key is unchanged, so `initState` will not run again.
    if (oldWidget.type != widget.type) _applyTypeFilter();
  }

  void _applyTypeFilter() {
    final type = widget.type;
    if (type != null) {
      Future.microtask(() {
        if (!mounted) return;
        if (DeviceUtil.isMobileLayout(context)) {
          ref.read(favoritePageProvider.notifier).setTypeFilter(type);
        } else {
          ref.read(homeDashboardProvider.notifier).setType(type);
        }
      });
    }
  }

  void _openDetail(BuildContext context, Favorite favorite) {
    final meta = findMeta(ref, favorite.package);
    if (meta == null) return;
    openDetail(context, meta, favorite.url);
  }

  Future<void> _confirmDelete(BuildContext context, Favorite favorite) =>
      confirmRemoveFavorite(context, ref, favorite);

  Widget _buildTile(BuildContext context, Favorite favorite) {
    // AniList progress line: "WATCHING · Ep 8/12" when the account
    // is linked and the title matches an entry. Read from the favorite state's
    // `anilistByTitle` join via `select` — the favorite page is ONE service
    // now (no separate lookup provider). `select` on the specific title's
    // entry so only the cards whose AniList data changes rebuild.
    final anilist = ref.watch(
      favoritePageProvider.select(
        (s) => s.anilistByTitle[normalizeTitle(favorite.title)],
      ),
    );
    // When a type is selected, every card is that type — the type badge on
    // each cover is redundant (the header already says "Video"/"Manga"/
    // "Novel"), so hide it to declutter.
    final hideTypeBadge = ref
        .watch(favoritePageProvider.select((s) => s.selectedTypes))
        .isNotEmpty;
    final progress = ref.watch(favoriteProgressProvider(favorite));
    final selecting = ref.watch(
      favoriteSelectionProvider.select((s) => s != null),
    );
    final ticked = ref.watch(
      favoriteSelectionProvider.select((s) => s?.contains(favorite) ?? false),
    );
    final anyTicked = ref.watch(
      favoriteSelectionProvider.select((s) => s?.isNotEmpty ?? false),
    );
    final selection = ref.read(favoriteSelectionProvider.notifier);
    void toggle() {
      context.theme.hapticFeedback.selectionClick();
      selection.toggle(favorite);
    }

    return SwipeReveal(
      key: Key(favorite.id.toString()),
      enabled: !selecting,
      id: favorite,
      openRow: _openTile,
      icon: FLucideIcons.heartMinus,
      label: 'common.remove'.i18n,
      actionWidth: 72,
      borderRadius: context.theme.style.borderRadius.md,
      onAction: () => removeFavoriteWithUndo(ref, favorite),
      child: ContextMenuRegion(
        label: favorite.title,
        actions: () => [
          ContextMenuAction(
            label: 'favorite.tags'.i18n,
            detail: favoriteTagsLabel(ref, favorite),
            icon: FLucideIcons.tag,
            onPress: () => showFavoriteTagsSheet(context, [favorite]),
          ),
          ContextMenuAction(
            label: 'common.select'.i18n,
            icon: FLucideIcons.squareCheck,
            onPress: () => selection.start(favorite),
          ),
          ContextMenuAction(
            label: 'common.remove_favorite'.i18n,
            icon: FLucideIcons.heartMinus,
            destructive: true,
            onPress: () => _confirmDelete(context, favorite),
          ),
        ],
        builder: (context, open) => OpenTitleMark(
          package: favorite.package,
          url: favorite.url,
          child: _FavoriteCard(
            title: favorite.title,
            // Status alone; the count sits in the corner.
            subtitle: _sentenceCase(anilist?.status ?? ''),
            progress: progress,
            anilist: anilist,
            imageUrl: favorite.cover,
            type: stringToExtensionType(favorite.type),
            score: anilist?.score,
            hideTypeBadge: hideTypeBadge,
            ticked: selecting ? ticked : null,
            dimmed: anyTicked && !ticked,
            onTap: selecting ? toggle : () => _openDetail(context, favorite),
            onLongPress: selecting ? toggle : open,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(
      favoritePageProvider.select((s) => s.filteredFavorites),
    );

    return DeviceUtil.deviceWidget(
      context: context,
      desktop: FavoriteDesktopView(
        onOpen: _openDetail,
        onRemove: _confirmDelete,
      ),
      mobile: _FavoriteMobileView(favorites: favorites, buildTile: _buildTile),
    );
  }
}

class _FavoriteMobileView extends HookConsumerWidget {
  const _FavoriteMobileView({required this.favorites, required this.buildTile});

  final List<Favorite> favorites;
  final Widget Function(BuildContext, Favorite) buildTile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scrollController = useScrollController();
    final axisCnt = DeviceUtil.isMobileLayout(context)
        ? (MediaQuery.of(context).size.width ~/ 140).clamp(2, 8)
        : (MediaQuery.of(context).size.width * .875 ~/ 160).clamp(2, 12);

    final selecting = ref.watch(
      favoriteSelectionProvider.select((s) => s != null),
    );

    return PopScope(
      // System back leaves select mode first, not the page.
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(favoriteSelectionProvider.notifier).stop();
      },
      child: MiruScaffold.mobile(
        childPad: false,
        scrollController: scrollController,
        sliverHeaders: [
          // Title bar: Forui SnapSheetHeader (same as the extension page),
          // collapsing like the sibling pages.
          StaticSliverHeaderDelegate(
            maxExtent: SnapSheetHeader.tabExtent,
            // Selecting: the count and the way out stay on screen.
            minExtent: selecting ? SnapSheetHeader.tabExtent : 0,
            child: AnimatedSwitcher(
              duration: _modeDuration,
              child: selecting ? const _SelectionHeader() : const _PageHeader(),
            ),
          ),
          // Pinned search + tag row under the title (Forui style, same pattern
          // as the extension page's searchHeaderSliver). The type filter now
          // lives in the header's upper-right (MediaTypeTabs), so this block
          // is just search + the tag row — no separate type row.
          searchHeaderSliver(
            context,
            // search field (~54) + gap (2) + tag row (40) = ~96, plus the
            // Column's own vertical padding (2+4). 104 leaves headroom so the
            // Column never overflows inside the pinned header.
            // Large text grows the field.
            extent:
                104 +
                16 *
                    (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 1),
            child: const _FavoriteControls(),
          ),
        ],
        slivers: [
          if (favorites.isEmpty)
            SliverFillRemaining(
              child: Center(child: Text('common.no_results'.i18n)),
            )
          else
            SliverPadding(
              // Bottom 190: bottom-nav clearance.
              padding: const EdgeInsets.fromLTRB(
                kPageGutter,
                6,
                kPageGutter,
                190,
              ),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  crossAxisCount: axisCnt,
                  // Cover (2/3) is the card's only content — the title/subtitle
                  // are overlaid on it, so the cell is exactly the cover's
                  // aspect (width/height = 1/1.5 = 0.667). The old 0.5 forced
                  // each cell to 2× its width, leaving ~0.5×width of empty
                  // space below the 2/3 cover — that was the "large gap". 0.667
                  // makes the cell hug the cover with no dead space.
                  childAspectRatio: 0.667,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => buildTile(context, favorites[index]),
                  childCount: favorites.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Page ⇄ select mode, in the header and on the tiles.
const _modeDuration = Duration(milliseconds: 200);

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) => SnapSheetHeader(
    title: 'favorite.name'.i18n,
    padding: const EdgeInsets.fromLTRB(
      kPageGutter,
      0,
      kPageGutter,
      SnapSheetHeader.tabBottom,
    ),
    suffix: const [_FavoriteHeaderActions()],
  );
}

/// The count in the title's own place and size, and the way out.
class _SelectionHeader extends ConsumerWidget {
  const _SelectionHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      favoriteSelectionProvider.select((s) => s?.length ?? 0),
    );
    return SnapSheetHeader(
      title: count == 0
          ? 'favorite.select_titles'.i18n
          : 'download.selected_count'.i18n.fill({'count': '$count'}),
      padding: const EdgeInsets.only(
        left: kPageGutter,
        bottom: SnapSheetHeader.tabBottom,
      ),
      titleBuilder: (title) => Semantics(liveRegion: true, child: title),
      suffix: [
        SizedBox(
          height: 44,
          child: FButton(
            variant: .ghost,
            mainAxisSize: .min,
            onPress: ref.read(favoriteSelectionProvider.notifier).stop,
            child: Text('common.done'.i18n),
          ),
        ),
      ],
    );
  }
}

/// Pinned controls: a Forui search field, then the two filter tiers as
/// DISTINCT grouped blocks — a labelled "type" track and a labelled "tags"
/// row. Two identically-styled stacked rows read as one homogeneous list
/// (Gestalt similarity/proximity); the labels make the hierarchy explicit
/// instead of leaving the user to guess which row is which.
class _FavoriteControls extends HookConsumerWidget {
  const _FavoriteControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritePageProvider);
    final searchController = useTextEditingController(text: state.query);

    return Padding(
      padding: const EdgeInsets.fromLTRB(kPageGutter, 2, kPageGutter, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchFieldRow(
            field: searchField(
              controller: searchController,
              hint: 'common.search_for_favorites'.i18n,
              onChange: (value) {
                ref
                    .read(favoritePageProvider.notifier)
                    .filterWithKeyword(value);
              },
              onSubmit: (value) {
                ref
                    .read(favoritePageProvider.notifier)
                    .filterWithKeyword(value);
              },
            ),
            // Both narrow the list, so they sit together.
            trailing: SizedBox.square(
              dimension: 44,
              child: FButton.icon(
                variant: .outline,
                semanticsLabel: 'common.filter'.i18n,
                onPress: () => showFavoriteGroupSheet(context),
                child: const Icon(FLucideIcons.slidersHorizontal, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 2),
          // Type filter now lives in the header's upper-right (see
          // MediaTypeTabs). This block keeps only search + the tag row.
          const SizedBox(height: 40, child: _FavoriteTagRow()),
        ],
      ),
    );
  }
}

/// A tag chip for the favorites "tags" row.
///
/// Deliberately distinct from the type-filter chips: a tag chip leads with a
/// small primary-colored dot + the group name + a dimmed count, so the tags
/// row reads as a different facet. Uses Forui theme colors only (user
/// directive: too many colors confuse) — the dot and the selected fill both
/// use the single `primary` token, so all tags read as one cohesive set.
class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Reuse the Search page's SearchPill (the app's real filter-pill, built on
    // FButton with primary/outline variants + count). Same component as the
    // search filter strip — one filter-chip language across the app, no
    // lookalike. Uses the default minHeight (28) exactly like the search
    // filter strip, so the pills are pixel-identical.
    return SearchPill(
      label: label,
      count: count,
      selected: selected,
      onTap: onTap,
    );
  }
}

class _FavoriteHeaderActions extends ConsumerWidget {
  const _FavoriteHeaderActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final types = ref.watch(
      favoritePageProvider.select((s) => s.selectedTypes),
    );
    return MediaTypeTabs(
      selected: types.firstOrNull,
      onChanged: ref.read(favoritePageProvider.notifier).setTypeFilter,
    );
  }
}

/// Ordering for two favorite-group names.
///
/// Case-folded compare first so casing never reorders a tag, then raw code
/// points as a tie-break so names that fold equal (e.g. `あ１` vs a full-width
/// variant) keep a stable, deterministic order instead of depending on the
/// list's incoming order.
int compareFavoriteGroupNames(String a, String b) {
  final folded = a.trim().toLowerCase().compareTo(b.trim().toLowerCase());
  return folded != 0 ? folded : a.compareTo(b);
}

/// Most titles first; a tie falls back to the name.
int compareFavoriteTagsBySize(FavoriteGroup a, FavoriteGroup b) {
  final size = b.favorites.length.compareTo(a.favorites.length);
  return size != 0 ? size : compareFavoriteGroupNames(a.name, b.name);
}

/// The tag row of the filter block: a single horizontal scroll of ALL the
/// user's tags, with Select PINNED at the end (outside the scroll). The user can have
/// unlimited tags; they all scroll, and the filter button beside the search
/// field opens the full sheet for the long tail. No '+N' chip, no 'All' chip (the header's
/// 'All' type tab + the filter sheet handle clearing).
/// (The type filter lives in the header's upper-right — see
/// [MediaTypeTabs].)
class _FavoriteTagRow extends ConsumerWidget {
  const _FavoriteTagRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final selectedGroups = ref.watch(
      favoritePageProvider.select((s) => s.selectedFavoriteGroups),
    );
    // Long-press's visible twin; pointless once selecting.
    final canSelect =
        ref.watch(favoriteSelectionProvider.select((s) => s == null)) &&
        ref.watch(favoritePageProvider.select((s) => s.favorites.isNotEmpty));
    final selectedNames = {
      for (final g in selectedGroups) favoriteGroupKey(g.name),
    };
    // Fullest tags first: the empty ones end up out of the way.
    final sortedGroups = [...groups]..sort(compareFavoriteTagsBySize);

    return Row(
      children: [
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: sortedGroups.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final group = sortedGroups[index];
              return SizedBox(
                height: 44,
                child: Center(
                  child: _TagChip(
                    label: group.name,
                    count: group.favorites.length,
                    selected: selectedNames.contains(
                      favoriteGroupKey(group.name),
                    ),
                    onTap: () => ref
                        .read(favoritePageProvider.notifier)
                        .toggleGroupName(group.name),
                  ),
                ),
              );
            },
          ),
        ),
        if (canSelect) ...[
          // The chips scroll, this doesn't.
          Container(
            width: 1,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: context.theme.colors.border,
          ),
          _SelectButton(
            onTap: () {
              context.theme.hapticFeedback.mediumImpact();
              ref.read(favoriteSelectionProvider.notifier).start();
            },
          ),
        ],
      ],
    );
  }
}

/// Starts batch editing. A pill's height beside the pills, hit over the
/// whole rail.
class _SelectButton extends StatelessWidget {
  const _SelectButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.theme.colors.foreground;
    return FTappable(
      onPress: onTap,
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(FLucideIcons.squareCheck, size: 16, color: color),
            Text(
              'common.select'.i18n,
              style: context.theme.typography.body.xs.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Forui-style favorite card: a 2/3 cover on top, then title + source on the
/// solid card canvas below (the FCard media-browser pattern). Replaces the
/// old `MiruMobileTile`, which drew title/source text over the cover art and
/// failed WCAG AA contrast.
///
/// Top corners: this episode left, the whole series right.
/// Bottom: title, score + AniList status.
class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.type,
    this.score,
    this.progress,
    this.anilist,
    this.hideTypeBadge = false,
    this.ticked,
    this.dimmed = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final String subtitle;
  final String? imageUrl;
  final ExtensionType? type;
  final double? score;
  final FavoriteProgress? progress;

  /// Series count when there is no local history.
  final FavoriteAnilist? anilist;
  final bool hideTypeBadge;

  /// Null outside select mode.
  final bool? ticked;

  /// Others are ticked, this one isn't.
  final bool dimmed;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.md;
    final scored = (score ?? 0) > 0;
    final card = GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ContextMenuTarget(
        borderRadius: radius.resolve(Directionality.of(context)),
        child: MiruCard(
          style: FCardStyleDelta.delta(
            decoration: .boxDelta(
              borderRadius: radius,
              border: .all(color: colors.border, width: 1),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          // Single cohesive tile: the title + subtitle are overlaid on the
          // bottom of the cover with a gradient scrim (Netflix/Apple TV poster
          // style) — one image tile instead of image + text-below. The
          // gradient ramps to ~92% black at the bottom edge so white text keeps
          // WCAG AA contrast over unpredictable cover art, plus a text shadow.
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImageWidget(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  loadingChild: ColoredBox(
                    color: colors.muted,
                    child: const Center(child: FCircularProgress()),
                  ),
                  errChild: FavoriteCoverFallback(title: title, type: type),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.4, 0.7, 1.0],
                        colors: [
                          Colors.black.withAlpha(0),
                          Colors.black.withAlpha(150),
                          Colors.black.withAlpha(235),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  // One edge with the title and the checkbox.
                  top: 8,
                  left: 8,
                  right: 8,
                  child: _Corners(
                    type: type,
                    showType: !hideTypeBadge,
                    progress: progress,
                    anilist: anilist,
                    // The checkbox takes the right one while selecting.
                    rightTaken: ticked != null,
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.typography.body.xs2.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.25,
                          shadows: _textShadow,
                        ),
                      ),
                      if (scored || subtitle.isNotEmpty)
                        Text.rich(
                          TextSpan(
                            children: [
                              if (scored) ...[
                                const TextSpan(
                                  text: '★ ',
                                  style: TextStyle(color: Colors.amber),
                                ),
                                TextSpan(text: '${score!.round()}'),
                                if (subtitle.isNotEmpty)
                                  const TextSpan(text: '  ·  '),
                              ],
                              TextSpan(text: subtitle),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.theme.typography.body.xs2.copyWith(
                            color: Colors.white.withAlpha(204),
                            fontWeight: FontWeight.w500,
                            shadows: _textShadow,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      checked: ticked,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          card,
          if (ticked case final ticked?) ...[
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: _modeDuration,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    // The picks stay in full colour, the rest steps back.
                    color: Colors.black.withValues(alpha: dimmed ? 0.5 : 0),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: ticked ? 1 : 0),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IgnorePointer(child: _TickMark(ticked: ticked)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Photo-picker mark over cover art: an open ring, or a filled check.
class _TickMark extends StatelessWidget {
  const _TickMark({required this.ticked});

  final bool ticked;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return AnimatedContainer(
      duration: _modeDuration,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ticked ? colors.primary : Colors.black.withValues(alpha: 0.3),
        border: Border.all(
          color: ticked ? colors.primary : Colors.white.withValues(alpha: 0.9),
          width: 1.5,
        ),
      ),
      child: AnimatedScale(
        scale: ticked ? 1 : 0,
        duration: _modeDuration,
        curve: Curves.easeOutBack,
        child: Icon(
          FLucideIcons.check,
          size: 15,
          color: colors.primaryForeground,
        ),
      ),
    );
  }
}

const _textShadow = [
  Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
];

/// "WATCHING" → "Watching".
String _sentenceCase(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Left: ring = how far into the latest episode, type glyph (not under a type
/// filter), its number; not started: the type's name.
/// Right: finished / total of the series.
class _Corners extends StatelessWidget {
  const _Corners({
    required this.type,
    required this.showType,
    required this.rightTaken,
    this.progress,
    this.anilist,
  });

  final ExtensionType? type;
  final bool showType;
  final bool rightTaken;
  final FavoriteProgress? progress;
  final FavoriteAnilist? anilist;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final a = anilist;
    final percent = p == null ? '' : '${(p.episode * 100).round()}%';
    final (int done, int total) = switch ((p, a)) {
      (final p?, _) => (p.done, p.total),
      (_, final a?) when a.total > 0 && a.progress > 0 => (a.progress, a.total),
      _ => (0, 0),
    };
    final style = context.theme.typography.body.xs2.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      height: 1.2,
      // Counts keep their width as they change.
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final left = [
      if (p != null) _Ring(value: p.episodeDone ? 1 : p.episode),
      if (showType && type != null)
        Icon(extensionTypeIcon(type!), size: 12, color: Colors.white),
      if (p != null) ...[
        Text(switch (p.number) {
          final n? => _episodeChip(n),
          _ => percent,
        }, style: style),
      ] else if (showType && type != null)
        Text(_typeLabel, style: style),
    ];
    final right = [
      if (total > 0 && !rightTaken) ...[
        if (done >= total)
          const Icon(FLucideIcons.check, size: 12, color: Colors.white),
        Text('$done/$total', style: style),
      ],
    ];
    if (left.isEmpty && right.isEmpty) return const SizedBox();
    return Semantics(
      label: [
        if (showType) _typeLabel,
        if (p != null) ...[
          if (p.number case final n?) _episodeChip(n),
          if (!p.episodeDone) 'favorite.episode_at'.fill({'percent': percent}),
        ],
        if (total > 0)
          'favorite.finished_of'.fill({'done': '$done', 'total': '$total'}),
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        spacing: 4,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (left.isNotEmpty)
            Flexible(child: _pill(left))
          else
            const SizedBox(),
          if (rightTaken)
            const SizedBox(width: 26)
          else if (right.isNotEmpty)
            Flexible(child: _pill(right)),
        ],
      ),
    );
  }

  /// [CoverIsland]'s look, with room for a ring.
  Widget _pill(List<Widget> children) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(160),
      borderRadius: BorderRadius.circular(5),
    ),
    // Large text / narrow tile: shrinks, never cut.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: children,
      ),
    ),
  );

  String _episodeChip(String n) => switch (type) {
    ExtensionType.bangumi => 'home.episode_chip',
    ExtensionType.manga => 'home.chapter_chip',
    _ => 'home.volume_chip',
  }.fill({'n': n});

  String get _typeLabel => switch (type) {
    ExtensionType.bangumi => 'VIDEO',
    ExtensionType.manga => 'MANGA',
    ExtensionType.fikushon => 'NOVEL',
    _ => 'MIXED',
  };
}

/// Fills clockwise; a check once full.
class _Ring extends StatelessWidget {
  const _Ring({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 12,
    child: value >= 1
        ? const Icon(FLucideIcons.check, size: 12, color: Colors.white)
        // forui's circular progress is indeterminate only.
        : CircularProgressIndicator(
            value: value,
            strokeWidth: 2.5,
            strokeAlign: BorderSide.strokeAlignInside,
            color: Colors.white,
            backgroundColor: Colors.white.withValues(alpha: 0.3),
          ),
  );
}

/// Styled fallback for a favorite whose extension returned no cover (common
/// for torrent/fansub sources). A layered charcoal gradient + a media-type
/// glyph + the title's leading characters — deliberately NOT a bare
/// "missing image" icon, which reads as a broken UI in the primary focal spot.
class FavoriteCoverFallback extends StatelessWidget {
  const FavoriteCoverFallback({super.key, required this.title, this.type});

  final String title;
  final ExtensionType? type;

  /// Strips release-group brackets and takes the first meaningful token, so
  /// the fallback shows something readable instead of "[Group] …".
  String get _initials {
    final cleaned = title
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
        .replaceAll(RegExp(r'[_\-]+'), ' ')
        .trim();
    if (cleaned.isEmpty) return '?';
    final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final head = words.take(2).join(' ');
    return head.length > 14 ? head.substring(0, 14) : head;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final icon = switch (type) {
      ExtensionType.bangumi => FLucideIcons.clapperboard,
      ExtensionType.manga => FLucideIcons.bookOpen,
      ExtensionType.fikushon => FLucideIcons.bookText,
      _ => FLucideIcons.library,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.muted,
            Color.lerp(colors.muted, colors.background, 0.5)!,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 26, color: colors.mutedForeground),
            const Spacer(),
            Text(
              _initials,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.sm.copyWith(
                color: colors.mutedForeground,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
