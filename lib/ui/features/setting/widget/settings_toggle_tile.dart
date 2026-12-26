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
    this.icon,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final Function(bool) onChanged;
  final IconData? icon;
  final bool isMobileLayout;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final val = useState(value);
    void set(bool next) {
      val.value = next;
      onChanged(next);
    }

    final prefix = icon == null ? null : Icon(icon);
    if (isMobileLayout) {
      // inert tile: its own onPress would steal the switch's taps
      return FTile(
        prefix: prefix,
        title: Text(title.i18n),
        subtitle: subtitle == null ? null : Text(subtitle!.i18n),
        suffix: FSwitch(value: val.value, enabled: enabled, onChange: set),
      );
    }
    // Desktop: the row is the switch, for pointer, keyboard and reader alike.
    return MergeSemantics(
      child: Semantics(
        toggled: val.value,
        child: SettingBaseTile(
          enabled: enabled,
          prefix: prefix,
          title: title,
          subtitle: subtitle,
          onTap: () => set(!val.value),
          child: IgnorePointer(
            child: ExcludeFocus(
              child: ExcludeSemantics(
                child: FSwitch(
                  value: val.value,
                  enabled: enabled,
                  onChange: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
