import 'package:flutter/widgets.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/dev_tool/dev_tool_page.dart';
import 'package:miru_alpha/ui/features/setting/mobile_proxy_page.dart';
import 'package:miru_alpha/ui/features/setting/setting_appearance.dart';
import 'package:miru_alpha/ui/features/setting/setting_backup.dart';
import 'package:miru_alpha/ui/features/setting/setting_download.dart';
import 'package:miru_alpha/ui/features/setting/setting_extension.dart';
import 'package:miru_alpha/ui/features/setting/setting_log.dart';
import 'package:miru_alpha/ui/features/setting/setting_network.dart';
import 'package:miru_alpha/ui/features/setting/setting_player.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_settings_view.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_sections.dart';

/// One pushed settings section (`/settings/general/<name>`); its title is the
/// landing row's.
class MobileSectionView extends StatelessWidget {
  const MobileSectionView({super.key, required this.name});

  final SideBarName name;

  @override
  Widget build(BuildContext context) => switch (name) {
    .general => const MobileSettingsView(),
    .appearance => SettingScaffold(
      title: name.title,
      child: const SettingAppearance(isMobileLayout: true),
    ),
    .extension => SettingScaffold(
      title: name.title,
      child: const SettingExtension(isMobile: true),
    ),
    .backup => SettingScaffold(
      title: name.title,
      child: const SettingBackup(isMobileLayout: true),
    ),
    .player => SettingScaffold(
      title: name.title,
      child: const SettingPlayer(isMobileLayout: true),
    ),
    .download => SettingScaffold(
      title: name.title,
      child: const SettingDownload(isMobileLayout: true),
    ),
    .proxy => const MobileProxyPage(),
    .network => SettingScaffold(
      title: name.title,
      child: const SettingNetwork(isMobileLayout: true),
    ),
    .advanced => SettingScaffold(
      title: name.title,
      child: const SettingLog(isMobileLayout: true),
    ),
    .developer => const DevToolPage(),
  };
}
