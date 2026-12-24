import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/detail/desktop_loaded_page.dart';
import 'package:miru_alpha/ui/features/detail/mobile_loaded_page.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_loading_skeleton.dart';

import './widget/index.dart';

class DetailLoadingPage extends StatefulHookConsumerWidget {
  const DetailLoadingPage({
    super.key,
    required this.meta,
    required this.detailUrl,
    this.items,
    this.index = 0,
  });
  final ExtensionMeta meta;
  final String detailUrl;

  /// Result list + tapped index when opened from a search/latest grid, used for
  /// desktop "previous / next" page navigation.
  final List<ExtensionListItem>? items;
  final int index;

  /// Convenience redirect from the router's [DetailParam] extra.
  factory DetailLoadingPage.fromParam(DetailParam param, {Key? key}) {
    return DetailLoadingPage(
      key: key,
      meta: param.meta,
      detailUrl: param.url,
      items: param.items,
      index: param.index,
    );
  }

  @override
  createState() => _DetailLoadPageState();
}

class _DetailLoadPageState extends ConsumerState<DetailLoadingPage> {
  /// Mirrors the detail page's scroll offset. The body (`MobileLoadedPage`)
  /// scrolls inside its own [CustomScrollView], so the outer sliver header
  /// never receives a changing `shrinkOffset`. We feed the real scroll offset
  /// here (via [MiruScaffold.onScrollChange]) and drive the header from it
  /// instead, so the header's title animation (and any logging) updates on
  /// scroll.
  final ValueNotifier<double> _scrollNotifier = ValueNotifier(0.0);

  /// Title known before the detail fetch resolves: the tapped result's
  /// title, falling back to the extension name.
  String get _partialTitle {
    final it = widget.items;
    if (it != null && widget.index >= 0 && widget.index < it.length) {
      return it[widget.index].title.isNotEmpty
          ? it[widget.index].title
          : widget.meta.name;
    }
    return widget.meta.name;
  }

  @override
  void dispose() {
    _scrollNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailPr = detialProvider(widget.detailUrl, meta: widget.meta);
    final detial = ref.watch(
      fetchDetailProvider(widget.meta.packageName, widget.detailUrl),
    );
    final favorite = ref.watch(detailPr.select((value) => value.favorite));
    return detial.when(
      data: (detial) => MiruScaffold.mobile(
        childPad: false,
        onScrollChange: (offset, progress) => _scrollNotifier.value = offset,
        sliverHeaders: [
          CustomSliverHeaderDelegate(
            maxExtent: 50,
            minExtent: 50,
            scrollPosition: _scrollNotifier,
            builder: (context, offset, progress) {
              final titleVisible = offset > 285;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: titleVisible
                      ? context.theme.colors.background
                      : Colors.transparent,
                  border: titleVisible
                      ? Border(
                          bottom: BorderSide(
                            color: context.theme.colors.border.withValues(
                              alpha: 0.6,
                            ),
                            width: 0.5,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: 20,
                          top: 4,
                          left: kPageBackGutter,
                        ),
                        child: Icon(
                          FLucideIcons.chevronLeft,
                          size: 28,
                          color: context.theme.colors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: IgnorePointer(
                        ignoring: !titleVisible,
                        child: AnimatedOpacity(
                          opacity: titleVisible ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 150),
                          curve: Curves.easeInOut,
                          child: AnimatedSlide(
                            offset: titleVisible
                                ? Offset.zero
                                : const Offset(0, -0.3),
                            duration: const Duration(milliseconds: 150),
                            curve: Curves.easeInOut,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  detial.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: context.theme.colors.foreground,
                                  ),
                                  softWrap: false,
                                ),
                                Text(
                                  widget.meta.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 11,
                                    color: context.theme.colors.mutedForeground,
                                  ),
                                  softWrap: false,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: FButton.icon(
                          variant: .ghost,
                          onPress: () {
                            context.push(
                              '/mobileWebView',
                              extra: WebviewParam(
                                meta: widget.meta,
                                url: widget.detailUrl,
                              ),
                            );
                          },
                          child: Icon(
                            FLucideIcons.globe,
                            size: 20,
                            color: context.theme.colors.primary,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: FButton.icon(
                          variant: .ghost,
                          onPress: () async {
                            if (favorite != null) {
                              await ref
                                  .read(detailPr.notifier)
                                  .removeFavorite(favorite);
                              return;
                            }
                            showDialog(
                              context: context,
                              builder: (context) => FavoriteDialog(
                                meta: widget.meta,
                                detailUrl: widget.detailUrl,
                                detail: detial,
                                detailPr: detailPr,
                              ),
                            );
                          },
                          child: HeartButton(
                            size: 20,
                            activeColor: context.theme.colors.primary,
                            inactiveColor: context.theme.colors.primary,
                            isLiked: favorite != null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        desktopBody: _DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: detial.title.isNotEmpty ? detial.title : _partialTitle,
          child: DesktopLoadedPage(
            detail: detial,
            meta: widget.meta,
            detailPr: detailPr,
            detailUrl: widget.detailUrl,
          ),
        ),
        mobileBody: MobileLoadedPage(
          detail: detial,
          detailPr: detailPr,
          meta: widget.meta,
          detailUrl: widget.detailUrl,
        ),
      ),
      error: (err, stack) => DeviceUtil.device(
        context: context,
        mobile: MiruScaffold.mobile(
          // As loaded: the skeleton pads itself, nothing shifts on arrival.
          childPad: false,
          sliverHeaders: [
            CustomSliverHeaderDelegate(
              maxExtent: 50,
              minExtent: 50,
              builder: (context, offset, progress) => _MobileDetailHeader(
                title: _partialTitle,
                meta: widget.meta,
                detailUrl: widget.detailUrl,
              ),
            ),
          ],
          // The load failed, so the page keeps the loading scaffold's shape —
          // the tapped card's title and cover stay real — and the retry tile
          // stands where the unfetchable sections would have been.
          mobileBody: MobileDetailSkeletonPage(
            meta: widget.meta,
            items: widget.items,
            index: widget.index,
            fetchError: err,
            fetchStack: stack,
            onFetchRetry: () => ref.invalidate(
              fetchDetailProvider(widget.meta.packageName, widget.detailUrl),
            ),
          ),
        ),
        desktop: _DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: _partialTitle,
          child: ErrorDisplay.grpc(
            err: err,
            stack: stack,
            onRefresh: () => ref.invalidate(
              fetchDetailProvider(widget.meta.packageName, widget.detailUrl),
            ),
          ),
        ),
      ),
      loading: () => DeviceUtil.device(
        context: context,
        mobile: MiruScaffold.mobile(
          // As loaded: the skeleton pads itself, nothing shifts on arrival.
          childPad: false,
          // Static chrome for the load: back so a slow fetch isn't a dead
          // end, the partial title the tapped card already knows, and the
          // webview shortcut. Favorite is omitted — its dialog needs the
          // loaded [Detail].
          sliverHeaders: [
            CustomSliverHeaderDelegate(
              maxExtent: 50,
              minExtent: 50,
              builder: (context, offset, progress) => _MobileDetailHeader(
                title: _partialTitle,
                meta: widget.meta,
                detailUrl: widget.detailUrl,
              ),
            ),
          ],
          desktopBody: DesktopDetailSkeletonContent(
            meta: widget.meta,
            items: widget.items,
            index: widget.index,
          ),
          mobileBody: MobileDetailSkeletonPage(
            meta: widget.meta,
            items: widget.items,
            index: widget.index,
          ),
        ),
        desktop: _DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: _partialTitle,
          child: DesktopDetailSkeletonContent(
            meta: widget.meta,
            items: widget.items,
            index: widget.index,
          ),
        ),
      ),
    );
  }
}

/// Static mobile chrome for the phases before the detail resolves (loading,
/// route-phase error): back so a slow or failed fetch isn't a dead end, the
/// partial title the tapped card already knows, and the webview shortcut.
/// Favorite is omitted — its dialog needs the loaded [Detail].
class _MobileDetailHeader extends StatelessWidget {
  const _MobileDetailHeader({
    required this.title,
    required this.meta,
    required this.detailUrl,
  });

  final String title;
  final ExtensionMeta meta;
  final String detailUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            Navigator.of(context).pop();
          },
          child: Padding(
            padding: const EdgeInsets.only(
              right: 20,
              top: 4,
              left: kPageBackGutter,
            ),
            child: Icon(
              FLucideIcons.chevronLeft,
              size: 28,
              color: context.theme.colors.primary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: context.theme.colors.primary,
            ),
          ),
        ),
        FButton.icon(
          variant: .ghost,
          onPress: () {
            context.push(
              '/mobileWebView',
              extra: WebviewParam(meta: meta, url: detailUrl),
            );
          },
          child: Icon(
            FLucideIcons.globe,
            size: 24,
            color: context.theme.colors.primary,
          ),
        ),
      ],
    );
  }
}

/// Desktop detail shell for every phase (loading / error / loaded): header +
/// body, with page shortcuts (Alt+← back, [ / ] prev / next, F5 / Ctrl+R
/// refresh).
class _DesktopDetailScaffold extends ConsumerWidget {
  const _DesktopDetailScaffold({
    required this.meta,
    required this.items,
    required this.index,
    required this.detailUrl,
    required this.title,
    required this.child,
  });

  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;
  final String detailUrl;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nav = _DetailPager(
      meta: meta,
      items: items,
      index: index,
      detailUrl: detailUrl,
    );
    final prev = nav.neighbor(false);
    final next = nav.neighbor(true);
    return MiruScaffold.desktop(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () {
            if (context.canPop()) context.pop();
          },
          const SingleActivator(LogicalKeyboardKey.bracketLeft): () {
            if (prev != null) nav.goTo(context, prev);
          },
          const SingleActivator(LogicalKeyboardKey.bracketRight): () {
            if (next != null) nav.goTo(context, next);
          },
          const SingleActivator(LogicalKeyboardKey.f5): () => nav.refresh(ref),
          const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
              nav.refresh(ref),
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              _DesktopDetailHeader(nav: nav, title: title),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Result-list walking + refresh for the desktop header and shortcuts.
class _DetailPager {
  const _DetailPager({
    required this.meta,
    required this.items,
    required this.index,
    required this.detailUrl,
  });

  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;
  final String detailUrl;

  bool get hasList => (items?.length ?? 0) > 1;

  ExtensionListItem? neighbor(bool next) {
    final list = items;
    if (list == null) return null;
    final i = index + (next ? 1 : -1);
    if (i < 0 || i >= list.length) return null;
    return list[i];
  }

  void goTo(BuildContext context, ExtensionListItem item) {
    context.pushReplacement(
      '/search/single/detail',
      extra: DetailParam(
        meta: meta,
        url: item.url,
        items: items,
        index: items!.indexOf(item),
      ),
    );
  }

  /// Route phase still loading/failed → re-run the fetch; loaded → refresh
  /// from the extension.
  Future<void> refresh(WidgetRef ref) async {
    final fetch = fetchDetailProvider(meta.packageName, detailUrl);
    final s = ref.read(fetch);
    if (s.isLoading) return;
    if (s.hasError) {
      ref.invalidate(fetch);
      return;
    }
    final detail = detialProvider(detailUrl, meta: meta);
    if (ref.read(detail).refreshing) return;
    // failure: toasted by the notifier
    final ok = await ref.read(detail.notifier).refreshFromExtension();
    if (ok) showSimpleToast('detail.refreshed'.i18n, 2);
  }
}

/// Desktop detail header: Back | breadcrumb (… › source › title) |
/// pager (‹ 3 / 20 ›) · refresh. Every icon carries a tooltip + shortcut.
class _DesktopDetailHeader extends ConsumerWidget {
  const _DesktopDetailHeader({required this.nav, required this.title});

  final _DetailPager nav;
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
