import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';

class SettingsToggleTile extends HookWidget with FTileMixin {
  const SettingsToggleTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isMobileLayout = false,
    this.onTap,
    this.icon,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final Function(bool) onChanged;
  final void Function()? onTap;
  final IconData? icon;
  final bool isMobileLayout;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final val = useState(value);
    if (isMobileLayout) {
      // The tile's own onPress would steal the switch's taps before the FSwitch
      // sees them, so the parent stays inert and the switch owns the gesture.
      return FTile(
        prefix: icon == null ? null : Icon(icon),
        title: Text(title.i18n),
        subtitle: subtitle == null ? null : Text(subtitle!.i18n),
        suffix: FSwitch(
          value: val.value,
          enabled: enabled,
          onChange: (value) {
            val.value = value;
            onChanged(value);
          },
        ),
      );
    }
    // Desktop: right-aligned in the control slot, flush with the selects'
    // and the slider badge's right edge (it sat centred in the 300px slot).
    return SettingBaseTile(
      title: title,
      subtitle: subtitle,
      child: Align(
        alignment: Alignment.centerRight,
        child: FSwitch(
          value: val.value,
          enabled: enabled,
          onChange: (value) {
            val.value = value;
            onChanged(value);
          },
        ),
      ),
    );
  }
}
