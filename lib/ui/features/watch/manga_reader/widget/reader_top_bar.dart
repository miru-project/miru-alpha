import 'dart:ui' show ImageFilter;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_button.dart';
import 'package:miru_alpha/ui/features/watch/widget/title_link.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Floating reader header: back affordance, title block, settings, and the
/// optional bookmark and chapter-list actions (left out when null).
///
/// Sits above the page canvas rather than in a [FScaffold] header so the manga
/// stays edge-to-edge underneath it.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.onOpenSettings,
    this.subtitle,
    this.onOpenDetail,
    this.onToggleChapters,
    this.onToggleBookmark,
    this.bookmarked = false,

    /// The display's top safe-area inset (status bar / notch). The bar's
    /// frosted chrome grows upward to COVER that strip — content stays below
    /// it — so the artwork never shows through above the bar as a bare band.
    this.topInset = 0,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  /// The title block's tap; null where the title has no page to go to.
  final VoidCallback? onOpenDetail;
  final VoidCallback? onToggleChapters;
  final VoidCallback onOpenSettings;
  final VoidCallback? onToggleBookmark;
  final bool bookmarked;

  /// Top safe-area inset carried inside the chrome (see the constructor).
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return ReaderBarChrome(
      // The chrome fills the safe area: the inset is padding ABOVE the row, so
      // the surface and its bottom hairline span from the very top of the
      // screen down past the buttons.
      padding: EdgeInsets.fromLTRB(4, 6 + topInset, 4, 6),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            ReaderIconAction(
              icon: FLucideIcons.chevronLeft,
              tooltip: 'reader.manga.back'.i18n,
              height: ReaderControlSize.touch,
              onPress: onBack,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: TitleLink(
                onPress: onOpenDetail,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReaderLabel(
                      title,
                      style: context.theme.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.foreground,
                      ),
                    ),
                    if (subtitle case final subtitle?)
                      ReaderLabel(
                        subtitle,
                        style: context.theme.typography.body.xs.copyWith(
                          color: colors.foreground,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (onToggleBookmark != null)
              ReaderIconAction(
                icon: bookmarked
                    ? FLucideIcons.bookmarkCheck
                    : FLucideIcons.bookmark,
                tooltip: 'reader.manga.bookmark'.i18n,
                height: ReaderControlSize.touch,
                selected: bookmarked,
                onPress: onToggleBookmark,
              ),
            if (onToggleChapters != null)
              ReaderIconAction(
                icon: FLucideIcons.tableOfContents,
                tooltip: 'reader.manga.chapters'.i18n,
                height: ReaderControlSize.touch,
                onPress: onToggleChapters,
              ),
            ReaderIconAction(
              icon: FLucideIcons.settings,
              tooltip: 'reader.manga.settings'.i18n,
              height: ReaderControlSize.touch,
              onPress: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}

/// Opacity of the reader's frosted surfaces.
///
/// Lower than the 0.85/0.9 the chrome started at: the artwork behind it is
/// blurred now, so a more transparent surface shows more of the page without
/// making the labels any harder to read.
const kReaderBarAlpha = 0.68;
const kReaderPanelAlpha = 0.74;
const kReaderPillAlpha = 0.68;

/// Blur sigma behind the reader's translucent surfaces.
///
/// A translucent colour alone leaves the artwork legible *through* the chrome:
/// page text and speech bubbles sit under the panel and fight the labels. A
/// frosted surface is what the reader actually needs — recognisable, but clearly
/// behind glass.
const kReaderSurfaceBlur = 16.0;

/// A translucent reader surface: the artwork behind it, blurred, with the
/// surface colour and border on top.
class ReaderSurface extends StatelessWidget {
  const ReaderSurface({
    super.key,
    required this.child,
    required this.color,
    this.borderRadius,
    this.border,
  });

  final Widget child;
  final Color color;
  final BorderRadius? borderRadius;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: border,
      ),
      child: child,
    );
    final radius = borderRadius;
    if (radius == null) {
      return ClipRect(
        child: BackdropFilter(filter: _blur, child: surface),
      );
    }
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(filter: _blur, child: surface),
    );
  }

  /// One filter for the whole reader: rebuilt on every frame otherwise, and
  /// [ImageFilter.blur] allocates.
  static final _blur = ImageFilter.blur(
    sigmaX: kReaderSurfaceBlur,
    sigmaY: kReaderSurfaceBlur,
  );
}

/// Edge-to-edge header surface: the reference header is a full-width bar with
/// only a bottom hairline, **not** a floating card like [ReaderChrome].
class ReaderBarChrome extends StatelessWidget {
  const ReaderBarChrome({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return ReaderSurface(
      color: colors.background.withValues(alpha: kReaderBarAlpha),
      border: Border(bottom: BorderSide(color: colors.border)),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

/// Translucent, fully-bordered floating surface used by the reader's control
/// panel (the reference's `rounded-2xl` bottom sheet).
class ReaderChrome extends StatelessWidget {
  const ReaderChrome({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return ReaderSurface(
      color: colors.background.withValues(alpha: kReaderPanelAlpha),
      borderRadius: .circular(16),
      border: Border.all(color: colors.border),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

/// Square icon button with a FORUI tooltip, used across the reader HUD.
class ReaderIconAction extends StatelessWidget {
  const ReaderIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPress,
    this.height = ReaderControlSize.compact,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPress;
  final double height;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return FTooltip(
      tipBuilder: (_, _) => Text(tooltip),
      child: ReaderButton(
        variant: selected ? .secondary : .ghost,
        height: height,
        square: true,
        onPress: onPress,
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        icon: Icon(icon, size: 20, semanticLabel: tooltip),
        child: const SizedBox.shrink(),
      ),
    );
  }
}
