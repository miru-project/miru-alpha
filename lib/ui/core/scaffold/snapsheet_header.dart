import 'package:miru_alpha/ui/core/scaffold/pane_media.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

class SnapSheetHeader extends StatelessWidget {
  const SnapSheetHeader({
    super.key,
    required this.title,
    this.description,
    this.padding,
    this.suffix = const <Widget>[],
    this.titleBuilder,
  });

  /// Tab pages: title box 2 from the top of a 56 bar, action row 44.
  static const double tabExtent = 56;
  static const double tabBottom = 10;

  final String title;

  /// Wraps the title text, e.g. to animate it; position and size stay.
  final Widget Function(Widget title)? titleBuilder;
  final String? description;
  final EdgeInsetsGeometry? padding;
  final List<Widget> suffix;
  @override
  Widget build(BuildContext context) {
    final text = Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
    return DecoratedBox(
      decoration: context.theme.scaffoldStyle.headerDecoration,
      child: Padding(
        padding:
            padding ?? EdgeInsetsGeometry.only(left: 0, bottom: 15, right: 10),
        child: FLabel(
          layout: .vertical,
          description: (description != null) ? Text(description!) : null,
          child: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              // Flexible so a long title ellipsizes instead of overflowing
              // the row when the suffix actions take their share of the bar.
              Flexible(child: titleBuilder?.call(text) ?? text),
              Row(children: suffix),
            ],
          ),
        ),
      ),
    );
  }
}

class SnapSheetNested extends StatelessWidget {
  const SnapSheetNested({
    super.key,
    required this.title,
    this.prefix,
    this.suffix,
  });
  final String title;
  final Widget? prefix;
  final Widget? suffix;

  const SnapSheetNested.back({super.key, required this.title, this.suffix})
    : prefix = const HeaderBack(hang: true);
  @override
  Widget build(BuildContext context) {
    // beside its list: the list's own title bar, on the same line
    if (prefix is HeaderBack && PaneRoot.of(context)) {
      return SnapSheetHeader(
        title: title,
        padding: const EdgeInsets.only(bottom: SnapSheetHeader.tabBottom),
        suffix: [?suffix],
      );
    }
    return Padding(
      padding: .only(bottom: 2, right: 12),
      child: Row(
        children: [
          prefix ?? const SizedBox.shrink(),
          Expanded(
            // After a hanging back button: title at 52, as on pages that
            // draw their own bar (back box 4 + 44, gap 4).
            child: Transform.translate(
              offset: Offset(prefix is HeaderBack ? -4 : 0, 0),
              child: Text(
                title,
                maxLines: 1,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          suffix ?? const SizedBox.shrink(),
        ],
      ),
    );
  }
}

class HeaderBack extends StatelessWidget {
  const HeaderBack({
    super.key,
    this.onTap,
    this.hang = false,
    this.color,
    this.close = false,
  });

  /// A cross: closes a page that stands beside another.
  final bool close;

  /// Defaults to the accent.
  final Color? color;

  final VoidCallback? onTap;

  /// Inside the page gutter: draws the glyph where a [kPageBackGutter] box
  /// would, the 44 hit box stays in bounds.
  final bool hang;

  @override
  Widget build(BuildContext context) {
    return FTappable(
      semanticsLabel: (close ? 'common.close' : 'common.back').i18n,
      onPress: onTap ?? () => leavePage(context),
      // 44x44 hit box (HIG 44pt / WCAG 2.5.5); the glyph keeps its old
      // left edge and its 28px size, the box just stops being 40x32.
      child: SizedBox(
        width: 44,
        height: 44,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Transform.translate(
            offset: Offset(hang ? kPageBackGutter - kPageGutter : 0, 0),
            child: Icon(
              close ? FLucideIcons.x : FLucideIcons.chevronLeft,
              size: close ? 24 : 28,
              color: color ?? context.theme.colors.primaryInk,
            ),
          ),
        ),
      ),
    );
  }
}
