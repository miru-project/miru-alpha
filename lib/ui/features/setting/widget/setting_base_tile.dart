import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A labelled row around one control.
///
/// Phone: control in the tile's `details`. Desktop: at the row's right edge,
/// at most [_controlMaxWidth] wide.
class SettingBaseTile extends StatelessWidget with FTileMixin {
  const SettingBaseTile({
    super.key,
    this.subtitle,
    required this.title,
    required this.child,
    this.isMobileLayout = false,
    this.enabled = true,
    this.prefix,
    this.onTap,
    this.wide = false,
  });

  /// A row of dots that must not wrap in the player's panel.
  final bool wide;
  final String title;
  final String? subtitle;
  final Widget child;
  final bool isMobileLayout;
  final bool enabled;
  final Widget? prefix;
  final VoidCallback? onTap;

  static const double _controlMaxWidth = 280;
  static const double _controlShare = 0.45;

  static const double _narrowShare = 0.65;

  @override
  Widget build(BuildContext context) {
    // Call sites pass a base key ('settings.x') or a suffixed one
    // ('settings.x.name'): derive both strings from the base.
    final base = title.endsWith('.name') || title.endsWith('.information')
        ? title.substring(0, title.lastIndexOf('.'))
        : title;
    final name = '$base.name'.i18n;
    final information = '$base.information'.i18n;
    final hasProperI18n = name != '$base.name';
    final titleText = hasProperI18n ? name : title.i18n;
    final subtitleText = hasProperI18n && information != '$base.information'
        ? information
        : subtitle?.i18n;

    if (isMobileLayout) {
      return FTile(
        onPress: onTap,
        prefix: prefix,
        title: Text(titleText),
        subtitle: subtitleText == null ? null : Text(subtitleText),
        details: child,
      );
    }

    return SettingRowDescription(
      text: subtitleText,
      builder: (context, width, description) => FTile(
        enabled: enabled,
        onPress: onTap,
        prefix: prefix,
        title: Text(titleText),
        subtitle: description,
        suffix: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth:
                (width *
                        (wide && width < SettingRowDescription.narrow
                            ? _narrowShare
                            : _controlShare))
                    .clamp(0.0, _controlMaxWidth),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Desktop: a row's description, or a tooltip where the row is too narrow for
/// it (the player's side panel).
class SettingRowDescription extends StatelessWidget {
  const SettingRowDescription({
    super.key,
    required this.text,
    required this.builder,
  });

  final String? text;
  final Widget Function(BuildContext context, double width, Widget? description)
  builder;

  static const double narrow = 480;

  /// The rest is the value's: long texts wrap instead of cutting it short.
  static const double _textShare = 0.6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final text = this.text;
      if (text == null || text.isEmpty) return builder(context, width, null);
      if (width < narrow) {
        return FTooltip(
          tipBuilder: (_, _) => ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(text),
          ),
          child: builder(context, width, null),
        );
      }
      return builder(
        context,
        width,
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width * _textShare),
          child: SettingDescription(text),
        ),
      );
    },
  );
}

/// A row's second line. forui's desktop tile sets it in 10 px, under the
/// 11 px floor (U-04): one step up there, stock on touch.
class SettingDescription extends StatelessWidget {
  const SettingDescription(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (DeviceUtil.isMobileLayout(context)) return Text(text);
    final xs = context.theme.typography.body.xs;
    return Text(
      text,
      // the tile's own limit is one line
      maxLines: 3,
      style: TextStyle(fontSize: xs.fontSize, height: 1.35),
    );
  }
}
