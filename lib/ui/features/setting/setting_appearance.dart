import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';

/// Colors and list looks.
class SettingAppearance extends ConsumerWidget {
  const SettingAppearance({super.key, this.isMobileLayout = false});

  final bool isMobileLayout;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsList(
    isMobileLayout: isMobileLayout,
    children: [
      SettingGroup(
        title: 'settings.landing.colors',
        children: buildAppearanceTiles(
          context,
          ref,
          isMobileLayout: isMobileLayout,
        ),
      ),
      SettingGroup(
        title: 'settings.landing.lists',
        children: [buildPageNumberTile(isMobileLayout: isMobileLayout)],
      ),
    ],
  );
}
