import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/detail_download_button.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/detail/desktop_loaded_page.dart';
import 'package:miru_alpha/ui/features/detail/mobile_loaded_page.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/detail_favorite_provider.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/ui/features/detail/widget/index.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/mobile_detail_header.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/desktop_detail_scaffold.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/detail_preview.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/desktop_detail_skeleton.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/mobile_detail_skeleton.dart';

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

  ExtensionListItem? get _tappedCard =>
      widget.items?.elementAtOrNull(widget.index);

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
    final favorite = ref.watch(
      detailFavoriteProvider((
        package: widget.meta.packageName,
        detailUrl: widget.detailUrl,
      )).select((f) => f.favorite),
    );
    // Favorites and history open the page without a card, but know the title.
    final last = ref.watch(detailPr.select((s) => s.historyList.firstOrNull));
    final card = _tappedCard;
    final preview = DetailPreview.of([
      (title: card?.title, cover: card?.cover),
      (title: favorite?.title, cover: favorite?.cover),
      (title: last?.title, cover: last?.cover),
    ]);
    final partialTitle = preview.title ?? widget.meta.name;
    return detial.when(
      data: (detial) => MiruScaffold.mobile(
        childPad: false,
        onScrollChange: (offset, progress) => _scrollNotifier.value = offset,
        sliverHeaders: [
          CustomSliverHeaderDelegate(
            maxExtent: SnapSheetHeader.tabExtent,
            minExtent: SnapSheetHeader.tabExtent,
            scrollPosition: _scrollNotifier,
            builder: (context, offset, progress) => MobileDetailHeader(
              title: detial.title,
              meta: widget.meta,
              detailUrl: widget.detailUrl,
              // The hero says it until its title has scrolled off.
              titleVisible: offset > _heroTitleEnd,
              download: DetailDownloadButton(
                detail: detial,
                meta: widget.meta,
                detailUrl: widget.detailUrl,
                detailPr: detailPr,
              ),
              favorite: DetailHeartButton(
                title: FavoriteTitle(
                  detail: detial,
                  meta: widget.meta,
                  detailUrl: widget.detailUrl,
                ),
              ),
            ),
          ),
        ],
        desktopBody: DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: detial.title.isNotEmpty ? detial.title : partialTitle,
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
              maxExtent: SnapSheetHeader.tabExtent,
              minExtent: SnapSheetHeader.tabExtent,
              builder: (context, offset, progress) => MobileDetailHeader(
                title: partialTitle,
                // Else it would say the source's name twice.
                titleVisible: preview.title != null,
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
            preview: preview,
            fetchError: err,
            fetchStack: stack,
            onFetchRetry: () => ref.invalidate(
              fetchDetailProvider(widget.meta.packageName, widget.detailUrl),
            ),
          ),
        ),
        desktop: DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: partialTitle,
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
              maxExtent: SnapSheetHeader.tabExtent,
              minExtent: SnapSheetHeader.tabExtent,
              builder: (context, offset, progress) => MobileDetailHeader(
                title: partialTitle,
                // Else it would say the source's name twice.
                titleVisible: preview.title != null,
                meta: widget.meta,
                detailUrl: widget.detailUrl,
              ),
            ),
          ],
          desktopBody: DesktopDetailSkeletonContent(
            meta: widget.meta,
            preview: preview,
          ),
          mobileBody: MobileDetailSkeletonPage(
            meta: widget.meta,
            preview: preview,
          ),
        ),
        desktop: DesktopDetailScaffold(
          meta: widget.meta,
          items: widget.items,
          index: widget.index,
          detailUrl: widget.detailUrl,
          title: partialTitle,
          child: DesktopDetailSkeletonContent(
            meta: widget.meta,
            preview: preview,
          ),
        ),
      ),
    );
  }
}

/// Scroll offset at which the hero's own title is gone.
const _heroTitleEnd = 60.0;
