import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/main_page/shell_frame.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/shell/shell_ui_provider.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// The desktop shell's navigation sidebar: connection-aware brand header,
/// the Overview group and the WebDAV footer. Extracted from `main_page.dart`
/// so the shell file keeps only layout; styled exactly like the sidebar it
/// replaced — plain Forui primitives, no bespoke accents.

class FIconNavItem {
  final String text;
  final IconData icon;
  final String? page;
  const FIconNavItem({required this.text, required this.icon, this.page});
}

/// The Library group's destinations (mock: Home, History, Favorite,
/// Download). Settings is absent from the nav: the header gear is the entry,
/// `/settings/*` keeps the root nav dark, and the settings page owns a
/// page-local section sidebar (user directive 2026-11-12).
final List<FIconNavItem> libraryNavItems = [
  FIconNavItem(text: 'common.home', icon: FLucideIcons.house, page: "/home"),
  FIconNavItem(
    text: 'common.history',
    icon: FLucideIcons.history,
    page: "/home/history",
  ),
  FIconNavItem(
    text: 'favorite.name',
    icon: FLucideIcons.bookHeart,
    page: "/home/favorite",
  ),
  FIconNavItem(
    text: 'download.name',
    icon: FLucideIcons.download,
    page: "/home/download",
  ),
];

/// The Discover group's destinations (mock: Search, Extensions). Search is a
/// normal per-extension source page; the header's command search (Ctrl K) is
/// the separate quick-access overlay (favorites + history + global search).
final List<FIconNavItem> discoverNavItems = [
  FIconNavItem(
    text: 'common.search',
    icon: FLucideIcons.search,
    page: "/search",
  ),
  FIconNavItem(
    text: 'extension.name',
    icon: FLucideIcons.blocks,
    page: "/extension",
  ),
  FIconNavItem(
    text: 'tracking.name',
    icon: FLucideIcons.clipboardClock,
    page: "/tracking",
  ),
];

/// Every root-nav destination in render order — the list the selection
/// resolver and the collapsed rail index into.
final List<FIconNavItem> sidebarNavItems = [
  ...libraryNavItems,
  ...discoverNavItems,
];

/// Root-nav selection resolver: the sidebar index whose [FIconNavItem.page]
/// is the current location's prefix. Pure so the route-sync contract is
/// unit-testable; the sidebar derives its highlight from this every build,
/// exactly like Android's bottom nav tracks the back stack. No settings
/// fallback: `/settings/*` is not a root-nav destination (the header gear
/// owns the entry; the settings page carries its own section sidebar).
int? sidebarIndexForLocation(String location, List<FIconNavItem> items) {
  // The router redirects '/' to '/home' (router_util.dart:116), so the bare
  // root location highlights the Home entry.
  if (location == '/') {
    return items.indexWhere((item) => item.page == '/home');
  }
  // Longest prefix wins: '/home/favorite' belongs to the Favorite entry,
  // never to the shorter '/home' prefix.
  int? best;
  var bestLength = -1;
  for (final (i, item) in items.indexed) {
    final page = item.page;
    if (page == null) continue;
    final matches =
        location == page ||
        location.startsWith('$page/') ||
        location.startsWith('$page?');
    if (matches && page.length > bestLength) {
      best = i;
      bestLength = page.length;
    }
  }
  return best;
}

/// Frequent Extensions (mock): the user's favorites grouped by source
/// package, connected-favorite count DESCENDING, capped at 4 — shared by the
/// expanded sidebar group and the collapsed rail (user directive 2026-11-13:
/// the rail keeps the group as single extension icons below a divider).
List<(ExtensionMeta, int)> frequentExtensionsFor(WidgetRef ref) {
  final favs = ref.watch(favoritePageProvider.select((s) => s.favorites));
  final extMeta = ref.watch(extensionPageProvider.select((s) => s.metaData));
  final favCounts = <String, int>{};
  for (final f in favs) {
    favCounts[f.package] = (favCounts[f.package] ?? 0) + 1;
  }
  return [
    for (final m in extMeta)
      if (favCounts[m.packageName] case final n? when n > 0) (m, n),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
}

class DesktopSidebar extends HookConsumerWidget {
  const DesktopSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The highlight FOLLOWS the route (Android bottom-nav semantics): it is
    // derived from GoRouterState on every build, never parked in a useState
    // that silently drifts after a deep link or a top-bar navigation.
    final location = GoRouterState.of(context).uri.toString();
    final selected = sidebarIndexForLocation(location, sidebarNavItems);
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    // Collapsed icon rail (header toggle / Ctrl+B): 64px, icons only, no
    // labels/counts/shelves — tooltips carry the names.
    final collapsed = ref.watch(sidebarCollapsedProvider);
    // Frequent Extensions (mock): favorites grouped by source package,
    // connected-favorite count DESCENDING — shared with the collapsed rail.
    final frequentExtensions = frequentExtensionsFor(ref);
    // Tags: every group in the user's drag order (the same order as the
    // favorites page and the tag sheet); the sidebar column scrolls.
    final sortedGroups = groups;

    final expandedRail = SafeFSidebar(
      autofocus: true,
      // no divider: the window header's border is right above
      header: const SizedBox(height: 6),
      // WebDAV: a row like the rest. No sync backend yet, so it says so and a
      // tap surfaces the WIP toast.
      footer: FSidebarGroup(
        children: [
          FSidebarItem(
            style: _rowStyle(context),
            icon: const Icon(FLucideIcons.cloud),
            label: _RowLabel(
              text: 'common.webdav'.i18n,
              badge: 'sidebar.not_synced'.i18n,
            ),
            onPress: _showWebdavWip,
          ),
        ],
      ),
      children: [
        _NavGroup(
          label: 'sidebar.library'.i18n,
          items: libraryNavItems,
          startIndex: 0,
          selected: selected,
        ),
        _NavGroup(
          label: 'sidebar.discover'.i18n,
          items: discoverNavItems,
          startIndex: libraryNavItems.length,
          selected: selected,
        ),
        // Frequent Extensions (mock): installed sources the user's favorites
        // come from — connected-favorite count descending, max 4. "+"
        // browses the store.
        if (frequentExtensions.isNotEmpty)
          FSidebarGroup(
            label: _GroupHeading('sidebar.frequent_extensions'.i18n),
            action: _GroupAction(
              label: 'sidebar.browse_extensions'.i18n,
              onPress: () => context.go('/extension'),
            ),
            children: [
              for (final (meta, _) in frequentExtensions)
                FSidebarItem(
                  style: _rowStyle(context),
                  icon: ExtensionIcon(meta: meta, size: 16),
                  label: _RowLabel(
                    text: meta.name,
                    badge: searchExtensionTypeLabel(meta.type),
                  ),
                  onPress: () => context.push(
                    '/search/single',
                    extra: SearchPageParam(meta: meta),
                  ),
                ),
            ],
          ),
        // Tags (mock): every favorite group with its connected-favorites
        // count, count DESCENDING, unlimited length — the sidebar column
        // scrolls. "+" opens the tag manager.
        FSidebarGroup(
          label: _GroupHeading('sidebar.tags'.i18n),
          action: _GroupAction(
            label: 'sidebar.manage_tags'.i18n,
            onPress: () => showFavoriteGroupSheet(context),
          ),
          children: [
            for (final (i, group) in sortedGroups.indexed)
              FSidebarItem(
                style: _rowStyle(context),
                icon: Icon(
                  FLucideIcons.tag,
                  color: kShelfDotColors[i % kShelfDotColors.length],
                ),
                label: _RowLabel(
                  text: group.name,
                  badge: '${group.favorites.length}',
                ),
                onPress: () {
                  final notifier = ref.read(favoritePageProvider.notifier);
                  for (final selected
                      in ref
                          .read(favoritePageProvider)
                          .selectedFavoriteGroups) {
                    notifier.toggleGroupName(selected.name);
                  }
                  notifier.toggleGroupName(group.name);
                  context.go('/home/favorite');
                },
              ),
          ],
        ),
      ],
    );

    // Discrete width switch (user directive 2026-11-13, "snappy"): the width
    // JUMPS instead of animating. Interpolating 240→64 squeezed the expanded
    // rail through intermediate widths and threw RenderFlex overflows every
    // expand; the morphing panel icon in the header carries the motion now.
    return SizedBox(
      width: collapsed ? 64 : 240,
      child: collapsed ? _CollapsedRail(selected: selected) : expandedRail,
    );
  }
}

/// One labelled nav group (mock: "Library", "Discover"): forui's own
/// [FSidebarGroup.label] renders the heading, indices offset by [startIndex]
/// so the shared selection resolver's index matches [sidebarNavItems].
class _NavGroup extends StatelessWidget {
  const _NavGroup({
    required this.label,
    required this.items,
    required this.startIndex,
    required this.selected,
  });

  final String label;
  final List<FIconNavItem> items;
  final int startIndex;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    return FSidebarGroup(
      label: _GroupHeading(label),
      children: [
        for (var j = 0; j < items.length; j++) ...[
          FSidebarItem(
            style: _rowStyle(context),
            label: _NavLabel(index: startIndex + j),
            icon: Icon(items[j].icon),
            onPress: () {
              if (items[j].page != null) context.go(items[j].page!);
            },
            selected: selected == startIndex + j,
          ),
        ],
      ],
    );
  }
}

/// The collapsed 64px icon rail: nav icons (tooltips carry the names, the
/// selected one keeps forui's secondary fill), a divider, then the Frequent
/// Extensions as single extension icons (user directive 2026-11-13) — the
/// same real-icon treatment as the expanded group — and the WebDAV icon at
/// the bottom. Labels, counts and tags hide.
class _CollapsedRail extends ConsumerWidget {
  const _CollapsedRail({required this.selected});

  final int? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    // Capped at 4: the rail is a fixed-height column (no scroll) — the same
    // cap the mock gave the group.
    final frequent = frequentExtensionsFor(ref).take(4).toList();
    return Column(
      children: [
        // short windows: the icons scroll, WebDAV stays
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 8),
                for (final (i, item) in sidebarNavItems.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: FTooltip(
                      tipAnchor: .centerLeft,
                      childAnchor: .centerRight,
                      tipBuilder: (_, _) => Text(item.text.i18n),
                      child: FButton.icon(
                        variant: selected == i ? .secondary : .ghost,
                        size: .sm,
                        style: selected == i
                            ? .delta(
                                decoration: .delta([
                                  .all(
                                    .shapeDelta(
                                      color: shellSelectedColor(colors),
                                    ),
                                  ),
                                ]),
                              )
                            : const .context(),
                        semanticsLabel: item.text.i18n,
                        onPress: item.page != null
                            ? () => context.go(item.page!)
                            : null,
                        child: Icon(item.icon, size: 18),
                      ),
                    ),
                  ),
                if (frequent.isNotEmpty) ...[
                  // The divider splits the nav menu from the extension icons.
                  FDivider(
                    style: FDividerStyleDelta.delta(
                      padding: EdgeInsetsGeometryDelta.value(
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      ),
                    ),
                  ),
                  for (final (meta, _) in frequent)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: FTooltip(
                        tipAnchor: .centerLeft,
                        childAnchor: .centerRight,
                        tipBuilder: (_, _) => Text(meta.name),
                        child: FButton.icon(
                          variant: .ghost,
                          size: .sm,
                          semanticsLabel: meta.name,
                          onPress: () => context.push(
                            '/search/single',
                            extra: SearchPageParam(meta: meta),
                          ),
                          child: ExtensionIcon(meta: meta, size: 18),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 10),
          child: FTooltip(
            tipAnchor: .centerLeft,
            childAnchor: .centerRight,
            tipBuilder: (_, _) =>
                Text('${'common.webdav'.i18n} · ${'sidebar.not_synced'.i18n}'),
            child: FButton.icon(
              variant: .ghost,
              size: .sm,
              semanticsLabel: 'common.webdav'.i18n,
              onPress: _showWebdavWip,
              child: const Icon(FLucideIcons.cloud, size: 18),
            ),
          ),
        ),
      ],
    );
  }
}

/// The mock's shelf dot palette (rose / sky / amber / purple cycle).
const kShelfDotColors = [
  Color(0xFFF43F5E),
  Color(0xFF38BDF8),
  Color(0xFFFBBF24),
  Color(0xFFA855F7),
];

/// The shell's sidebar frame: fixed 160-200px width, sticky header over a
/// scrollable content column over a sticky footer.
class SafeFSidebar extends StatelessWidget {
  final bool? autofocus;
  final Widget? header;
  final Widget? footer;
  final List<Widget>? children;
  final double? width;

  const SafeFSidebar({
    super.key,
    this.autofocus,
    this.header,
    this.footer,
    this.children,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: width ?? 200,
        maxWidth: width ?? 240,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header ?? const SizedBox(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: ListView(
                padding: EdgeInsets.zero,
                children: children ?? const [],
              ),
            ),
          ),
          footer ?? const SizedBox(),
        ],
      ),
    );
  }
}

/// A nav destination's label; Download carries its active count, hidden at
/// zero.
class _NavLabel extends ConsumerWidget {
  const _NavLabel({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = sidebarNavItems[index];
    final count = item.page == '/home/download'
        ? ref
                  .watch(downloadProvider)
                  .whenOrNull(data: (state) => state.active.length) ??
              0
        : 0;
    return _RowLabel(
      text: item.text.i18n,
      badge: switch (count) {
        0 => null,
        > 99 => '99+',
        _ => '$count',
      },
    );
  }
}

/// Every sidebar row's style: 32px pitch, the shell's selected/hover fill.
FSidebarItemStyleDelta _rowStyle(BuildContext context) => .delta(
  padding: .value(.symmetric(horizontal: 8, vertical: 6)),
  backgroundColor: .delta([
    .match({
      .selected,
      .hovered,
      .pressed,
    }, shellSelectedColor(context.theme.colors)),
  ]),
);

/// Row text + one right-aligned badge, every row in the same muted theme
/// (user directive 2026-11-13).
class _RowLabel extends StatelessWidget {
  const _RowLabel({required this.text, this.badge});

  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (badge case final badge?) ...[
          const SizedBox(width: 8),
          // as tall as the label line: the badge must not stretch its row
          Align(
            widthFactor: 1,
            heightFactor: 16 / 24,
            child: SmallBadge(
              label: badge,
              labelColor: context.theme.colors.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

/// Group heading, one height with or without a [_GroupAction] beside it.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _kHeadingHeight,
    child: Align(alignment: Alignment.centerLeft, child: Text(text)),
  );
}

const double _kHeadingHeight = 24;

/// A group's "+": glyph flush with the badges' right edge.
class _GroupAction extends StatelessWidget {
  const _GroupAction({required this.label, required this.onPress});

  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FTooltip(
      tipBuilder: (_, _) => Text(label),
      child: FTappable(
        semanticsLabel: label,
        onPress: onPress,
        builder: (_, states, _) => SizedBox(
          width: 28,
          height: _kHeadingHeight,
          child: Align(
            alignment: Alignment.centerRight,
            child: Icon(
              FLucideIcons.plus,
              size: 16,
              color: states.contains(FTappableVariant.hovered)
                  ? colors.foreground
                  : colors.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

void _showWebdavWip() => iconsMessageToast(
  title: 'common.wip'.i18n,
  icon: FLucideIcons.construction,
);
