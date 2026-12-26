import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class SettingPressTile extends StatelessWidget with FTileMixin {
  const SettingPressTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onPress,
    this.prefix,
  });
  final String title;
  final String subtitle;
  final VoidCallback onPress;
  final Widget? prefix;

  @override
  Widget build(BuildContext context) => FTile(
    prefix: prefix,
    title: Text(title.i18n),
    subtitle: SettingDescription(subtitle.i18n),
    onPress: onPress,
  );
}
