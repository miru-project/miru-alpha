import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class SettingBaseTile extends StatelessWidget with FTileMixin {
  const SettingBaseTile({
    super.key,
    this.subtitle,
    required this.title,
    required this.child,
    this.isMobileLayout = false,
    this.prefix,
    this.onTap,
    this.controlHeight = 36,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final bool isMobileLayout;
  final Widget? prefix;
  final VoidCallback? onTap;

  /// The control slot's height. Sliders need a taller slot than a switch or a
  /// dropdown because they carry their own readout line.
  final double controlHeight;

  /// Below this width the description leaves the row and becomes a tooltip.
  /// Label + description + control stacked three deep costs ~70px per setting;
  /// in a tall narrow panel that buries everything below the first screenful.
  /// The label and control stay on ONE line at every width — the old fixed
  /// 300px control slot is what used to starve the label onto the control.
  static const double _hideDescriptionBelow = 560;

  static const double _controlMaxWidth = 300;
  static const double _controlShare = 0.45;

  @override
  Widget build(BuildContext context) {
    // Call sites pass either a base key ('settings.x') or a fully-suffixed
    // one ('settings.x.name'). Derive from the BASE either way: appending
    // '.name'/'.information' to a suffixed key ('settings.x.name.name')
    // misses, and the subtitle lookup 'settings.x.name.information' misses
    // with it — which is why every slider/toggle row showed an empty
    // description.
    final base = title.endsWith('.name') || title.endsWith('.information')
        ? title.substring(0, title.lastIndexOf('.'))
        : title;
    var name = '$base.name'.i18n;
    var information = '$base.information'.i18n;

    // Check if the keys actually returned translated values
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

    // The whole row is the tap target on desktop too: the label+control Row
    // carries no gesture of its own, so without this wrapper the slider's
    // editor only ever opened in the mobile layout — the desktop settings
    // page's concurrency row was dead.
    return FTappable(
      onPress: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final compact = width.isFinite && width < _hideDescriptionBelow;
            final controlWidth = width.isFinite
                ? (width * _controlShare).clamp(0.0, _controlMaxWidth)
                : _controlMaxWidth;

            // Desktop type scale (forui tokens, not literals): the label is
            // lg/600 — the size the row had before the 13px shrink — and the
            // description sm, so it doesn't read as fine print under it.
            final typography = context.theme.typography;
            final label = FLabel(
              layout: .vertical,
              description: compact || subtitleText == null
                  ? null
                  : Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.sm.copyWith(
                        color: context.theme.colors.mutedForeground,
                      ),
                    ),
              child: Text(
                titleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.lg.copyWith(fontWeight: FontWeight.w600),
              ),
            );

            final labelled = compact && subtitleText != null
                ? Tooltip(message: subtitleText, child: label)
                : label;

            return Row(
              children: [
                if (prefix != null) ...[prefix!, const SizedBox(width: 10)],
                Expanded(child: labelled),
                const SizedBox(width: 12),
                SizedBox(
                  width: controlWidth,
                  height: controlHeight,
                  child: child,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
