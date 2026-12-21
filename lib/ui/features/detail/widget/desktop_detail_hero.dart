import 'package:extended_image/extended_image.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/core/animted_icon/heart.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_image_view.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_resume.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_tag_chips.dart';
import 'package:miru_alpha/ui/features/detail/widget/download_button.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite_dialog.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/utils/core/html_text.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Desktop hero spacing ladder (4/8/16/24).
abstract final class DesktopDetailSpacing {
  static const gutter = 24.0;
  static const section = 32.0;
  static const block = 16.0;
  static const tight = 8.0;
  static const coverWide = 220.0;
  static const coverCompact = 160.0;
  static const proseMax = 720.0;
}

/// Desktop detail hero: cover | title, source meta, tags, description,
/// action row (resume-aware Play, Download, Favorite, WebView).
class DesktopDetailHero extends ConsumerWidget {
  const DesktopDetailHero({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.compact,
    this.playbackEnabled = true,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  /// Narrow window: smaller cover.
  final bool compact;

  /// False while the detail fetch failed: Play greys out.
  final bool playbackEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coverW = compact
        ? DesktopDetailSpacing.coverCompact
        : DesktopDetailSpacing.coverWide;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DesktopDetailCover(detail: detail, width: coverW),
        const SizedBox(width: DesktopDetailSpacing.gutter),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectionArea(
                child: Text(
                  detail.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: context.theme.typography.body.xl3.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.4,
                    color: context.theme.colors.foreground,
                  ),
                ),
              ),
              const SizedBox(height: DesktopDetailSpacing.tight),
              _MetaRow(
                detail: detail,
                meta: meta,
                detailUrl: detailUrl,
                detailPr: detailPr,
              ),
              if (DetailTagChips.metadataTagsOf(
                detail,
                meta.type,
              ).isNotEmpty) ...[
                const SizedBox(height: DesktopDetailSpacing.block),
                DetailTagChips(
                  detail: detail,
                  meta: meta,
                  detailPr: detailPr,
                  tmdbFallback: false,
                ),
              ],
              const SizedBox(height: DesktopDetailSpacing.block),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: DesktopDetailSpacing.proseMax,
                ),
                child: _Description(desc: detail.desc),
              ),
              const SizedBox(height: DesktopDetailSpacing.gutter),
              _Actions(
                detail: detail,
                meta: meta,
                detailUrl: detailUrl,
                detailPr: detailPr,
                playbackEnabled: playbackEnabled,
              ),
              if (!playbackEnabled) ...[
                const SizedBox(height: DesktopDetailSpacing.tight),
                Text(
                  'detail.playback_offline'.i18n,
                  style: context.theme.typography.body.xs.copyWith(
                    color: context.theme.colors.mutedForeground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 2:3 poster; tap opens the zoomable viewer.
class DesktopDetailCover extends StatelessWidget {
  const DesktopDetailCover({
    super.key,
    required this.detail,
    required this.width,
  });

  final Detail detail;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width * 1.5,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.theme.colors.border),
      ),
      child: DetailImageView(
        detail: detail,
        coverUrl: detail.cover ?? '',
        child: ImageWidget(
          imageUrl: detail.cover ?? '',
          fit: BoxFit.cover,
          errChild: MiruCard(
            child: Center(child: Icon(FLucideIcons.cloudAlert)),
          ),
        ),
      ),
    );
  }
}

/// Source icon + name • item count • favorited / favorite groups.
class _MetaRow extends ConsumerWidget {
  const _MetaRow({
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(detailPr.select((v) => v.favorite));
    final groups = ref.watch(detailPr.select((v) => v.favoriateGroup));
    final style = context.theme.typography.body.sm.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    final dot = Text('•', style: style);
    final count = (detail.episodes ?? const <ExtensionEpisodeGroup>[]).fold(
      0,
      (sum, g) => sum + g.urls.length,
    );
    final countKey = meta.type == ExtensionType.bangumi
        ? 'detail.episode_count'
        : 'detail.chapter_count';
    void openFavorite() => showDialog(
      context: context,
      builder: (_) => FavoriteDialog(
        meta: meta,
        detailUrl: detailUrl,
        detail: detail,
        detailPr: detailPr,
      ),
    );

    return Wrap(
      spacing: DesktopDetailSpacing.tight,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SourceIcon(meta: meta),
            const SizedBox(width: 6),
            Text(meta.name, style: style),
          ],
        ),
        if (count > 0) ...[
          dot,
          Text(countKey.fill({'count': '$count'}), style: style),
        ],
        if (favorite != null) ...[
          dot,
          if (groups == null || groups.isEmpty)
            SmallBadge(
              label: 'media.favorited'.i18n,
              variant: .secondary,
              onPress: openFavorite,
            )
          else
            for (final g in groups)
              SmallBadge(
                label: '#${g.name}',
                variant: .secondary,
                onPress: openFavorite,
              ),
        ],
      ],
    );
  }
}

class _SourceIcon extends StatelessWidget {
  const _SourceIcon({required this.meta});
  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context) {
    final icon = meta.icon;
    if (icon == null || icon.isEmpty) {
      return TextCover(seed: meta.name, size: 16);
    }
    return ExtendedImage.network(
      MiruRequest.proxyUrl(icon).toString(),
      retries: 1,
      width: 16,
      height: 16,
      loadStateChanged: (state) =>
          state.extendedImageLoadState == LoadState.failed
          ? TextCover(seed: meta.name, size: 16)
          : null,
    );
  }
}

/// Rich-text synopsis, 4 lines collapsed; toggle only when it overflows.
class _Description extends HookWidget {
  const _Description({required this.desc});
  final String? desc;

  static const _collapsedLines = 4;

  @override
  Widget build(BuildContext context) {
    final expanded = useState(false);
    final text = desc?.trim() ?? '';
    final style = context.theme.typography.body.sm.copyWith(
      color: context.theme.colors.mutedForeground,
      height: 1.5,
    );
    if (text.isEmpty) {
      return Text('media.no_description'.i18n, style: style);
    }
    final span = htmlToSpan(text, style: style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: span,
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: SelectionArea(
                child: Text.rich(
                  span,
                  maxLines: expanded.value ? null : _collapsedLines,
                  overflow: expanded.value ? null : TextOverflow.ellipsis,
                ),
              ),
            ),
            if (overflows || expanded.value)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FButton(
                  variant: .ghost,
                  size: .sm,
                  mainAxisSize: .min,
                  onPress: () => expanded.value = !expanded.value,
                  suffix: Icon(
                    expanded.value
                        ? FLucideIcons.chevronUp
                        : FLucideIcons.chevronDown,
                  ),
                  child: Text(
                    expanded.value
                        ? 'media.show_less'.i18n
                        : 'media.read_more'.i18n,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One primary (Play) + outline secondaries + ghost WebView.
class _Actions extends ConsumerWidget {
  const _Actions({
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.playbackEnabled,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;
  final bool playbackEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = DetailResume(
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
      detailPr: detailPr,
    )..watchDeps(ref);
    final target = resume.targetIndex(ref);
    final badge = resume.remainingBadge(ref, target);
    final name = resume.targetName(ref, target);
    final favorite = ref.watch(detailPr.select((v) => v.favorite));
    final canPlay = playbackEnabled && target != null;

    final play = FButton(
      mainAxisSize: .min,
      onPress: canPlay ? () => resume.playNext(context, ref) : null,
      prefix: const Icon(FLucideIcons.play),
      suffix: badge == null
          ? null
          : Text(
              badge,
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.primaryForeground.withAlpha(200),
              ),
            ),
      child: Text(resume.ctaLabel(ref, target)),
    );

    return Wrap(
      spacing: DesktopDetailSpacing.tight,
      runSpacing: DesktopDetailSpacing.tight,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (name != null)
          FTooltip(tipBuilder: (_, _) => Text(name), child: play)
        else
          play,
        DownloadButton(
          varient: .outline,
          isIcon: false,
          detail: detail,
          meta: meta,
          detailUrl: detailUrl,
        ),
        FButton(
          mainAxisSize: .min,
          variant: .outline,
          prefix: HeartButton(
            size: 16,
            activeColor: context.theme.colors.primary,
            inactiveColor: context.theme.colors.foreground,
            isLiked: favorite != null,
          ),
          onPress: () async {
            final fav = favorite;
            if (fav != null) {
              await ref.read(detailPr.notifier).removeFavorite(fav);
              return;
            }
            if (!context.mounted) return;
            showDialog(
              context: context,
              builder: (_) => FavoriteDialog(
                meta: meta,
                detailUrl: detailUrl,
                detail: detail,
                detailPr: detailPr,
              ),
            );
          },
          child: Text(
            favorite != null ? 'media.favorited'.i18n : 'favorite.title'.i18n,
          ),
        ),
        FButton(
          mainAxisSize: .min,
          variant: .ghost,
          prefix: const Icon(FLucideIcons.globe),
          onPress: () => context.push(
            '/mobileWebView',
            extra: WebviewParam(meta: meta, url: detailUrl),
          ),
          child: Text('common.webview'.i18n),
        ),
      ],
    );
  }
}
