import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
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
  /// desktop surface always keeps the inline dropdown — so both fall back
  /// to the plain radios shape.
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
    if (isMobileLayout) {
      return FSelectMenuTile(
        prefix: icon == null ? null : Icon(icon),
        enabled: enabled,
        // `initial` seeds the tile's OWN notifier: without it the internal
        // selection starts empty, and — worse — the tile keeps its own
        // controller across rebuilds, so a value persisted elsewhere never
        // shows. The mirror below is updated in onChange for the label.
        selectControl: FMultiValueControl<String>.managedRadio(
          initial: selected.value,
          onChange: (value) {
            selected.value = value.first;
            onChanged(value.first);
          },
        ),

        // The stored value is often a RAW enum/string ('wifiOnly', 'en') —
        // look the LABEL up through the same map the menu builds, falling
        // back to .i18n so an unknown stored value still renders something.
        detailsBuilder: (_, val, _) {
          final entries = (entry == null)
              ? {for (final e in radios) e: e.i18n}
              : {for (final e in entry!) e.value: e.title.i18n};
          final label = entries[selected.value] ?? selected.value.i18n;
          return Text(label);
        },
        subtitle: subtitle == null ? null : Text(subtitle!.i18n),
        menu: (entry == null)
            ? radios
                  .map((e) => FSelectTile(title: Text(e.i18n), value: e))
                  .toList()
            : entry!
                  .map(
                    (e) =>
                        FSelectTile(title: Text(e.title.i18n), value: e.value),
                  )
                  .toList(),
        title: Text(title.i18n),
      );
    }
    return SettingBaseTile(
      title: title,
      subtitle: subtitle,
      child: FSelect<String>(
        enabled: enabled,
        control: FSelectControl.managed(
          initial: selected.value,
          onChange: (value) {
            if (value == null) return;
            selected.value = value;
            onChanged(value);
          },
        ),
        items: (entry == null)
            ? {for (final item in radios) item.i18n: item}
            : {for (final e in entry!) e.title.i18n: e.value},
      ),
    );
  }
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

/// The pinwheel bottom sheet behind [SettingsRadiosTile.pinwheel]: a finite
/// wheel over the whole option list, in the shared [_WheelSheetPanel].
/// FINITE, not the builder wheel — the builder variant is an infinite wheel
/// that keeps asking for indices past the ends, and clamping those to the
/// edge entry renders the edge option repeated above/below itself (three
/// "Neutral" rows when neutral was selected). Changes apply live while the
/// sheet is open; Confirm just closes it.
Future<void> _showPinwheelSheet(
  BuildContext context, {
  required String title,
  required List<RadioTileEntry> entries,
  required String selected,
  required void Function(String) onChanged,
}) {
  final index = entries.indexWhere((e) => e.value == selected);
  return showFSheet<void>(
    context: context,
    side: .btt,
    mainAxisMaxRatio: 0.5,
    builder: (sheetContext) => _WheelSheetPanel(
      title: title.i18n,
      onConfirm: () => Navigator.of(sheetContext).pop(),
      child: SizedBox(
        height: 220,
        child: FPicker(
          // The default dims the off-centre rows to 25% opacity, which
          // turns swatches into near-invisible dots. The wheel is a
          // PALETTE here: every row has to stay readable, because the
          // whole point is picking at a glance.
          style: const FPickerStyleDelta.delta(overAndUnderCenterOpacity: 0.9),
          control: FPickerControl.managed(
            initial: [index < 0 ? 0 : index],
            onChange: (indexes) {
              if (indexes.isEmpty) return;
              onChanged(entries[indexes.first].value);
            },
          ),
          children: [
            FPickerWheel(
              itemExtent: 44,
              children: [
                for (final entry in entries)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (entry.swatch != null) ...[
                        ColorDot(color: entry.swatch!),
                        const SizedBox(width: 8),
                      ],
                      // Entries carry raw i18n keys, the same contract
                      // the menu path renders through — an un-translated
                      // key overflows the wheel's row slot.
                      Text(entry.title.i18n),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Opaque rounded-top panel for the wheel sheet.
///
/// FORUI's `showFSheet` draws only a barrier and no surface of its own, so
/// without this the settings list reads straight through the picker wheel.
/// The panel takes its colour from the context theme (`colors.card`), which
/// follows whichever FTheme the sheet was pushed under.
class _WheelSheetPanel extends StatelessWidget {
  const _WheelSheetPanel({
    required this.title,
    required this.onConfirm,
    required this.child,
  });

  final String title;
  final VoidCallback onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: colors.border),
          left: BorderSide(color: colors.border),
          right: BorderSide(color: colors.border),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                FButton(
                  size: .sm,
                  onPress: onConfirm,
                  child: Text('common.confirm'.i18n),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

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
