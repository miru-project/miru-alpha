import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/desktop_detail_scaffold.dart';

/// Desktop detail header: Back | breadcrumb (… › source › title) |
/// pager (‹ 3 / 20 ›) · refresh. Every icon carries a tooltip + shortcut.
class DesktopDetailHeader extends ConsumerWidget {
  const DesktopDetailHeader({
    super.key,
    required this.nav,
    required this.title,
  });

  final DetailPager nav;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final prev = nav.neighbor(false);
    final next = nav.neighbor(true);
    final fetchLoading = ref.watch(
      fetchDetailProvider(
        nav.meta.packageName,
        nav.detailUrl,
      ).select((s) => s.isLoading),
    );
    final notifierLoading = ref.watch(
      detialProvider(
        nav.detailUrl,
        meta: nav.meta,
      ).select((s) => s.status == DetialStatus.loading || s.refreshing),
    );
    final busy = fetchLoading || notifierLoading;
    final muted = context.theme.typography.body.sm.copyWith(
      color: colors.mutedForeground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final bar = Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          _HeaderIcon(
            tip: '${'common.back'.i18n}  ·  Alt+←',
            icon: FLucideIcons.arrowLeft,
            onPress: context.canPop() ? () => context.pop() : null,
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 20, color: colors.border),
          const SizedBox(width: 12),
          Expanded(
            child: _DetailBreadCrumb(sourceName: nav.meta.name, title: title),
          ),
          const SizedBox(width: 12),
          if (nav.hasList) ...[
            _HeaderIcon(
              tip: prev == null
                  ? 'detail.previous_item'.i18n
                  : '${'detail.previous_item'.i18n}: ${prev.title}  ·  [',
              icon: FLucideIcons.chevronLeft,
              onPress: prev == null ? null : () => nav.goTo(context, prev),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 56),
              child: Text(
                'detail.position'.fill({
                  'index': '${nav.index + 1}',
                  'total': '${nav.items!.length}',
                }),
                textAlign: TextAlign.center,
                style: muted,
              ),
            ),
            _HeaderIcon(
              tip: next == null
                  ? 'detail.next_item'.i18n
                  : '${'detail.next_item'.i18n}: ${next.title}  ·  ]',
              icon: FLucideIcons.chevronRight,
              onPress: next == null ? null : () => nav.goTo(context, next),
            ),
            const SizedBox(width: 8),
          ],
          _HeaderIcon(
            tip: busy
                ? 'detail.refreshing'.i18n
                : '${'detail.refresh'.i18n}  ·  F5',
            icon: FLucideIcons.refreshCw,
            busy: busy,
            onPress: busy ? null : () => nav.refresh(ref),
          ),
        ],
      ),
    );
    // busy line over the header border: no reflow
    return Stack(
      children: [
        bar,
        if (busy)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SizedBox(
              height: 2,
              child: FProgress(semanticsLabel: 'detail.refreshing'.i18n),
            ),
          ),
      ],
    );
  }
}

/// Ghost icon button with a tooltip; [busy] swaps the glyph for a spinner
/// in the same box (no reflow).
class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.tip,
    required this.icon,
    required this.onPress,
    this.busy = false,
  });

  final String tip;
  final IconData icon;
  final VoidCallback? onPress;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FTooltip(
      tipBuilder: (_, _) => Text(tip),
      child: FButton.icon(
        variant: .ghost,
        onPress: onPress,
        child: busy
            ? const SizedBox.square(dimension: 16, child: FCircularProgress())
            : Icon(icon),
      ),
    );
  }
}

/// Route breadcrumb with readable labels: known sections localized, the
/// source page shows the source name, the current page shows the title.
/// Tapping an ancestor pops back to it.
class _DetailBreadCrumb extends HookWidget {
  const _DetailBreadCrumb({required this.sourceName, required this.title});

  final String sourceName;
  final String title;

  static const _sectionKeys = {
    'home': 'common.home',
    'search': 'common.search',
    'history': 'common.history',
    'settings': 'common.settings',
  };

  String _label(String seg, bool last) {
    if (last) return title;
    if (seg == 'single') return sourceName;
    final key = _sectionKeys[seg];
    if (key != null) return key.i18n;
    return seg.isEmpty ? seg : seg[0].toUpperCase() + seg.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    useListenable(router.routeInformationProvider);
    final location =
        router.routerDelegate.state.fullPath ??
        router.routerDelegate.currentConfiguration.fullPath;
    final segments = location.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) {
      return Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.sm.copyWith(
          fontWeight: FontWeight.w500,
        ),
      );
    }

    return FBreadcrumb(
      children: [
        for (final (i, seg) in segments.indexed)
          FBreadcrumbItem(
            current: i == segments.length - 1,
            onPress: i == segments.length - 1
                ? null
                : () {
                    for (var n = segments.length - 1 - i; n > 0; n--) {
                      if (!context.canPop()) return;
                      context.pop();
                    }
                  },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: i == segments.length - 1 ? 420 : 160,
              ),
              child: Text(
                _label(seg, i == segments.length - 1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
            ),
          ),
      ],
    );
  }
}
