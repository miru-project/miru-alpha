import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/dev_tool/dev_tool_page.dart';
import 'package:miru_alpha/ui/features/setting/mobile_proxy_page.dart';
import 'package:miru_alpha/ui/features/setting/setting_download.dart';
import 'package:miru_alpha/ui/features/setting/setting_extension.dart';
import 'package:miru_alpha/ui/features/setting/setting_log.dart';
import 'package:miru_alpha/ui/features/setting/setting_network.dart';
import 'package:miru_alpha/ui/features/setting/setting_player.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_settings_view.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';

/// One pushed settings section (`/settings/general/<name>`); its title is the
/// landing row's.
class MobileSectionView extends StatelessWidget {
  const MobileSectionView({super.key, required this.name});

  final SideBarName name;

  @override
  Widget build(BuildContext context) => switch (name) {
    .general => const MobileSettingsView(),
    .appearance => const SettingScaffold(
      title: 'settings.labels.appearance.name',
      child: _Appearance(),
    ),
    .extension => const SettingScaffold(
      title: 'settings.landing.repos',
      child: SettingExtension(isMobile: true),
    ),
    .player => const SettingScaffold(
      title: 'settings.landing.player',
      child: SettingPlayer(isMobileLayout: true),
    ),
    .download => const SettingScaffold(
      title: 'download.page_title',
      child: SettingDownload(isMobileLayout: true),
    ),
    .proxy => const MobileProxyPage(),
    .network => const SettingScaffold(
      title: 'settings.landing.core',
      child: SettingNetwork(isMobileLayout: true),
    ),
    .advanced => const SettingScaffold(
      title: 'settings.landing.logs',
      child: SettingLog(isMobileLayout: true),
    ),
    .developer => const DevToolPage(),
  };
}

class _Appearance extends ConsumerWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.only(bottom: 40),
    children: [
      SettingGroup(
        isMobileLayout: true,
        title: 'settings.landing.colors',
        children: buildAppearanceTiles(context, ref, isMobileLayout: true),
      ),
      const SizedBox(height: 16),
      SettingGroup(
        isMobileLayout: true,
        title: 'settings.landing.lists',
        children: [buildPageNumberTile(isMobileLayout: true)],
      ),
    ],
  );
}
