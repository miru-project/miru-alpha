import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class SnapSheetHeader extends StatelessWidget {
  const SnapSheetHeader({
    super.key,
    required this.title,
    this.description,
    this.padding,
    this.suffix = const <Widget>[],
  });

  final String title;
  final String? description;
  final EdgeInsetsGeometry? padding;
  final List<Widget> suffix;
  @override
  Widget build(BuildContext context) {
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
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 28,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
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
    : prefix = const HeaderBack();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .only(bottom: 2, right: 12),
      child: Row(
        children: [
          prefix ?? const SizedBox.shrink(),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          suffix ?? const SizedBox.shrink(),
        ],
      ),
    );
  }
}

class HeaderBack extends StatelessWidget {
  const HeaderBack({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FTappable(
      semanticsLabel: 'common.back'.i18n,
      onPress:
          onTap ??
          () {
            Navigator.of(context).pop();
          },
      // 44x44 hit box (HIG 44pt / WCAG 2.5.5); the glyph keeps its old
      // left edge and its 28px size, the box just stops being 40x32.
      child: SizedBox(
        width: 44,
        height: 44,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Icon(
            FLucideIcons.chevronLeft,
            size: 28,
            color: context.theme.colors.primary,
          ),
        ),
      ),
    );
  }
}
