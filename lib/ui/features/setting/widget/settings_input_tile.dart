import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';

class SettingsInputTile extends StatelessWidget with FTileMixin {
  const SettingsInputTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.initialValue,
    required this.onChanged,
    this.hintText,
    this.onTap,
    this.icon,
    this.description,
    this.defaultValue,
    this.isMobileLayout = false,
  });
  final String title;
  final String? subtitle;
  final String initialValue;
  final String? hintText;
  final String? description;
  final String? defaultValue;
  final void Function(String) onChanged;
  final void Function()? onTap;
  final IconData? icon;
  final bool isMobileLayout;

  @override
  Widget build(BuildContext context) {
    if (isMobileLayout) {
      return FTile(
        prefix: icon == null ? null : Icon(icon),
        title: Text(title.i18n),
        subtitle: subtitle == null ? null : Text(subtitle!.i18n),
        suffix: const Icon(FLucideIcons.chevronRight),
        // A tile with its own tap action (the download directory's system
        // picker) owns the row — the type-a-path dialog is the fallback for
        // tiles without one.
        onPress:
            onTap ??
            () {
              showMiruDialog(
                context: context,
                title: Text(title.i18n),
                actions: [
                  FButton(
                    size: .sm,
                    child: Text('common.confirm'.i18n),
                    onPress: () => Navigator.of(context).pop(),
                  ),
                  if (defaultValue == null)
                    FButton(
                      size: .sm,
                      variant: .outline,
                      child: Text('common.cancel'.i18n),
                      onPress: () => Navigator.of(context).pop(),
                    )
                  else
                    FButton(
                      size: .sm,
                      variant: .destructive,
                      child: Text('common.reset'.i18n),
                      onPress: () {
                        onChanged(defaultValue!);
                        Navigator.of(context).pop();
                      },
                    ),
                ],
                body: Form(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      if (description != null)
                        Padding(
                          padding: .only(bottom: 10),
                          child: Text(description!.i18n),
                        ),
                      FTextField(
                        hint: hintText?.i18n,
                        control: FTextFieldControl.managed(
                          initial: TextEditingValue(text: initialValue),
                          onChange: (value) => onChanged(value.text),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
      );
    }
    return SettingBaseTile(
      title: title,
      subtitle: subtitle,
      prefix: icon == null ? null : Icon(icon),
      child: _InlineField(tile: this),
    );
  }
}

/// Desktop: edits in the row; [SettingsInputTile.onTap] becomes a browse
/// button in the field.
class _InlineField extends HookWidget {
  const _InlineField({required this.tile});

  final SettingsInputTile tile;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: tile.initialValue);
    final saved = useRef(tile.initialValue);
    // written elsewhere (the folder picker): show it
    useEffect(() {
      saved.value = tile.initialValue;
      if (controller.text != tile.initialValue) {
        controller.text = tile.initialValue;
      }
      return null;
    }, [tile.initialValue]);
    final browse = tile.onTap;
    return FTextField(
      hint: tile.hintText?.i18n,
      control: FTextFieldControl.managed(
        controller: controller,
        onChange: (value) {
          // selection moves notify too
          if (value.text == saved.value) return;
          saved.value = value.text;
          tile.onChanged(value.text);
        },
      ),
      suffixBuilder: browse == null
          ? null
          : (_, _, _) => FTooltip(
              tipBuilder: (_, _) => Text('settings.select_directory'.i18n),
              child: FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: 'settings.select_directory'.i18n,
                onPress: browse,
                child: const Icon(FLucideIcons.folderOpen),
              ),
            ),
    );
  }
}
