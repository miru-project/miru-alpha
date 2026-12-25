import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/provider/app_update_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_update_alert.dart';
import 'package:miru_alpha/ui/features/setting/widget/update_status_icon.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// Settings tab on a phone: one-step settings inline, the rest one tap away.
class MobileSettingsView extends HookConsumerWidget {
  const MobileSettingsView({super.key});

  static const _groupGap = SizedBox(height: 16);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // values shown on the rows, written on other pages
    ref.watch(settingsRevisionProvider);
    final theme = MiruSettings.getSettingSync<String>(SettingKey.theme);
    final version = ref.watch(
      appUpdateProvider.select((s) => shortVersion(s.currentVersion)),
    );
    final scroll = useScrollController();

    // section = child route, so back pops to this list
    FTile section(
      IconData icon,
      String title,
      SideBarName name, {
      String? now,
    }) => FTile(
      prefix: Icon(icon),
      title: Text(title.i18n),
      details: now == null ? null : Text(now),
      suffix: const Icon(FLucideIcons.chevronRight),
      onPress: () => context.push('/settings/general/${name.name}'),
    );

    void checkForUpdate() {
      ref.read(appUpdateProvider.notifier).checkNow();
      // the answer is the banner on top of the list
      if (scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }

    return MiruScaffold.mobile(
      scrollController: scroll,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetHeader(
            title: 'common.settings'.i18n,
            padding: const EdgeInsets.only(bottom: SnapSheetHeader.tabBottom),
          ),
        ),
      ],
      slivers: [
        const SliverToBoxAdapter(child: SettingsUpdateAlert()),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: 80),
          sliver: SliverList.list(
            children: [
              FTileGroup(
                label: Text('common.general'.i18n),
                children: [
                  section(
                    FLucideIcons.palette,
                    'settings.labels.appearance.name',
                    .appearance,
                    now: 'settings.labels.$theme'.i18n,
                  ),
                  buildLanguageTile(ref, isMobileLayout: true),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.labels.content.name'.i18n),
                children: [
                  section(
                    FLucideIcons.blocks,
                    'settings.landing.repos',
                    .extension,
                  ),
                  buildTmdbKeyTile(isMobileLayout: true),
                  buildNsfwTile(ref, isMobileLayout: true),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.landing.playback'.i18n),
                children: [
                  section(FLucideIcons.tv, 'settings.landing.player', .player),
                  section(
                    FLucideIcons.download,
                    'download.page_title',
                    .download,
                  ),
                  section(
                    FLucideIcons.globe,
                    'settings.landing.proxy',
                    .proxy,
                    now: _proxyNow(),
                  ),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.about.name'.i18n),
                children: [
                  FTile(
                    prefix: const Icon(FLucideIcons.refreshCw),
                    title: Text('settings.update.check_now'.i18n),
                    details: version.isEmpty ? null : Text(version),
                    onPress: checkForUpdate,
                  ),
                  buildAutoUpdateTile(isMobileLayout: true),
                  FTile(
                    prefix: const Icon(FLucideIcons.scale),
                    title: Text('common.licenses'.i18n),
                    suffix: const Icon(FLucideIcons.chevronRight),
                    onPress: () => context.push('/license'),
                  ),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('common.advanced'.i18n),
                children: [
                  section(
                    FLucideIcons.scrollText,
                    'settings.landing.logs',
                    .advanced,
                  ),
                  section(
                    FLucideIcons.serverCog,
                    'settings.landing.core',
                    .network,
                  ),
                  FTile(
                    prefix: const Icon(FLucideIcons.terminal),
                    title: Text('settings.landing.dev_tools'.i18n),
                    suffix: const Icon(FLucideIcons.chevronRight),
                    onPress: () => context.push('/devTool'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Host in use, or off.
  static String _proxyNow() {
    final on = MiruSettings.getSetting<bool>(SettingKey.proxyActivate) ?? false;
    final host = Uri.tryParse(
      MiruSettings.getSetting<String>(SettingKey.proxy) ?? '',
    )?.host;
    return on && host != null && host.isNotEmpty
        ? host
        : 'settings.landing.off'.i18n;
  }
}
