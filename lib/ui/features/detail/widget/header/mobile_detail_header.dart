import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Mobile header of every phase. Before the detail resolves it has no
/// [favorite] (its dialog needs the loaded [Detail]) and says the title the
/// tapped card already knew.
///
/// A divider on the page gutter always parts it from the content.
class MobileDetailHeader extends StatelessWidget {
  const MobileDetailHeader({
    super.key,
    required this.title,
    required this.meta,
    required this.detailUrl,
    this.titleVisible = true,
    this.favorite,
    this.download,
  });

  final String title;
  final ExtensionMeta meta;
  final String detailUrl;

  final bool titleVisible;
  final Widget? favorite;
  final Widget? download;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    // Fixed height: two lines fit up to here, as in system nav bars.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DetailHeaderDivider(),
          Padding(
            // Right 0: the icon buttons' own 12 is the gutter.
            padding: const EdgeInsets.only(left: kPageBackGutter),
            child: Row(
              children: [
                // The accent is kept for Play.
                HeaderBack(
                  color: colors.foreground,
                  close: PaneRoot.of(context),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: ExcludeSemantics(
                    excluding: !titleVisible,
                    child: AnimatedOpacity(
                      opacity: titleVisible ? 1 : 0,
                      duration: duration,
                      child: AnimatedSlide(
                        offset: titleVisible
                            ? Offset.zero
                            : const Offset(0, 0.3),
                        duration: duration,
                        curve: Curves.easeOut,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.md.copyWith(
                                color: colors.foreground,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                            Text(
                              meta.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.xs2.copyWith(
                                color: colors.mutedForeground,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (download case final download?) _box(download),
                _box(
                  FButton.icon(
                    variant: .ghost,
                    semanticsLabel: 'common.webview'.i18n,
                    onPress: () => context.push(
                      '/mobileWebView',
                      extra: WebviewParam(meta: meta, url: detailUrl),
                    ),
                    child: Icon(
                      FLucideIcons.globe,
                      size: 20,
                      color: colors.foreground,
                    ),
                  ),
                ),
                if (favorite case final favorite?) _box(favorite),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _box(Widget child) =>
      SizedBox.square(dimension: 44, child: child);
}

/// Header | content, on the page gutter. In a [Stack].
class DetailHeaderDivider extends StatelessWidget {
  const DetailHeaderDivider({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    left: kPageGutter,
    right: kPageGutter,
    bottom: 0,
    height: 1,
    child: ColoredBox(color: context.theme.colors.border),
  );
}
