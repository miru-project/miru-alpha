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
  }) : entry = null;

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
  }) : radios = const [];

  final String title;
  final Map<String, Color>? color;
  final String? subtitle;
  final List<String> radios;
  final String value;
  final void Function(String) onChanged;
  final IconData? icon;
  final List<RadioTileEntry>? entry;
  final bool isMobileLayout;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final selected = useState(value);
    if (isMobileLayout) {
      return FSelectMenuTile(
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
  });

  final String value;
  final String title;
  final Widget? subtitle;
  final IconData? icon;
}
