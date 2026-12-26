import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Desktop list row with its own remove button.
class RemovableTile extends StatelessWidget with FTileMixin {
  const RemovableTile({
    super.key,
    required this.title,
    required this.onRemove,
    this.subtitle,
    this.details,
    this.selected,
    this.onPress,
  });

  final String title;
  final String? subtitle;
  final String? details;
  final VoidCallback onRemove;

  /// Radio mark; `null` = not a choice.
  final bool? selected;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => FTile(
    prefix: switch (selected) {
      null => null,
      true => const Icon(FLucideIcons.circleCheck),
      false => Icon(
        FLucideIcons.circle,
        color: context.theme.colors.mutedForeground,
      ),
    },
    selected: selected ?? false,
    title: Text(title),
    subtitle: subtitle == null ? null : SettingDescription(subtitle!),
    details: details == null ? null : Text(details!),
    suffix: FButton.icon(
      variant: .ghost,
      size: .sm,
      semanticsLabel: '${'common.remove'.i18n} $title',
      onPress: onRemove,
      child: const Icon(FLucideIcons.trash2),
    ),
    onPress: onPress,
  );
}
