import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/wheel_picker.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';

class SettingsRadiosTile extends HookWidget with FTileMixin {
  const SettingsRadiosTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.radios,
    required this.value,
    required this.onChanged,
    this.icon,
    this.color,
    this.isMobileLayout = false,
    this.enabled = true,
  }) : entry = null,
       pinwheel = false;

  const SettingsRadiosTile.detailed({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.entry,
    this.icon,
    this.color,
    this.isMobileLayout = false,
    this.enabled = true,
  }) : radios = const [],
       pinwheel = false;

  /// The pinwheel variant: the tile stays a compact row; TAPPING it pops a
  /// bottom sheet whose pinwheel holds the whole option list (swatches
  /// beside the labels). The wheel is for MOBILE single-value selections
  /// over MANY DISCRETE options — one option has nothing to spin, and the
  /// desktop surface always keeps the menu (with the swatches) — so both
  /// fall back to the plain radios shape.
  const SettingsRadiosTile.pinwheel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.entry,
    this.isMobileLayout = false,
    this.enabled = true,
  }) : radios = const [],
       icon = null,
       color = null,
       pinwheel = true;

  final String title;
  final Map<String, Color>? color;
  final String? subtitle;
  final List<String> radios;
  final String value;
  final void Function(String) onChanged;
  final IconData? icon;
  final List<RadioTileEntry>? entry;
  final bool isMobileLayout;

  /// Whether the mobile pick may spin the wheel (see the [pinwheel]
  /// constructor).
  final bool pinwheel;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final selected = useState(value);

    // The stored value is the source of truth when it changes from outside
    // (a reload, another surface); the wheel's own pick already wrote the
    // same value, so this is a no-op there.
    useEffect(() {
      if (selected.value != value) selected.value = value;
      return null;
    }, [value]);

    if (pinwheel && isMobileLayout && (entry?.length ?? 0) > 1) {
      final labelOf = {for (final e in entry!) e.value: e.title.i18n};
      return FTile(
        enabled: enabled,
        onPress: () => _showPinwheelSheet(
          context,
          title: title,
          entries: entry!,
          selected: selected.value,
          onChanged: (picked) {
            selected.value = picked;
            onChanged(picked);
          },
        ),
        title: Text(title.i18n),
        subtitle: subtitle == null ? null : Text(subtitle!.i18n),
        details: Text(
          labelOf[selected.value] ?? selected.value.i18n,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
          ),
        ),
        suffix: const Icon(FLucideIcons.chevronRight, size: 14),
      );
    }
    final options =
        entry ?? [for (final e in radios) RadioTileEntry(value: e, title: e)];
    // 'wifiOnly', 'en': stored values are raw, the label comes from the menu
    final current = options.where((e) => e.value == selected.value).firstOrNull;
    final label = current?.title.i18n ?? selected.value.i18n;

    Widget tile(Widget? description) => FSelectMenuTile<String>(
      prefix: icon == null ? null : Icon(icon),
      enabled: enabled,
      // `initial` seeds the tile's own notifier, kept across rebuilds
      selectControl: FMultiValueControl<String>.managedRadio(
        initial: selected.value,
        onChange: (value) {
          final next = value.first;
          if (next == selected.value) return;
          selected.value = next;
          onChanged(next);
        },
      ),
      detailsBuilder: (_, _, _) => switch (current?.swatch) {
        final swatch? when !isMobileLayout => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            ColorDot(color: swatch, size: 14),
            Text(label),
          ],
        ),
        _ => Text(label),
      },
      title: Text(title.i18n),
      subtitle: description,
      // long palettes scroll inside the window
      maxHeight: isMobileLayout ? double.infinity : _desktopMenuHeight,
      menu: [
        for (final e in options)
          FSelectTile(
            title: Text(e.title.i18n),
            value: e.value,
            details: e.swatch == null || isMobileLayout
                ? null
                : ColorDot(color: e.swatch!, size: 14),
          ),
      ],
    );

    if (isMobileLayout) {
      return tile(subtitle == null ? null : Text(subtitle!.i18n));
    }
    return SettingRowDescription(
      text: subtitle?.i18n,
      builder: (_, _, description) => tile(description),
    );
  }

  static const double _desktopMenuHeight = 300;
}

class RadioTileEntry {
  const RadioTileEntry({
    required this.value,
    required this.title,
    this.subtitle,
    this.icon,
    this.swatch,
  });

  final String value;
  final String title;
  final Widget? subtitle;
  final IconData? icon;

  /// The row's colour preview, shown beside the label by the pinwheel wheel
  /// and as the menu tile's leading dot elsewhere.
  final Color? swatch;
}

/// The wheel behind [SettingsRadiosTile.pinwheel]; a pick applies at once.
Future<void> _showPinwheelSheet(
  BuildContext context, {
  required String title,
  required List<RadioTileEntry> entries,
  required String selected,
  required void Function(String) onChanged,
}) => showLiveWheelSheet(
  context,
  title: title.i18n,
  initial: entries.indexWhere((e) => e.value == selected),
  onChanged: (i) => onChanged(entries[i].value),
  // A palette: every swatch has to stay readable.
  sideOpacity: 0.9,
  column: WheelColumn(
    count: entries.length,
    text: (i) => entries[i].title.i18n,
    label: title.i18n,
    row: (i) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (entries[i].swatch case final swatch?) ColorDot(color: swatch),
        Flexible(
          child: Text(
            entries[i].title.i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  ),
);

/// The round preview of a colour.
class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.color, this.size = 18});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: color == Colors.transparent
                ? context.theme.colors.border
                : color,
          ),
        ),
      ),
    );
  }
}
