import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/widget/general_setting_tiles.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_update_alert.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_sections.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// Settings tab on a phone: one-step settings inline, the rest one tap away.
class MobileSettingsView extends HookConsumerWidget {
  const MobileSettingsView({super.key, this.selected, this.onSelect});

  /// The section shown beside the list, on a tablet.
  final SideBarName? selected;

  /// Null: a section is a page of its own.
  final ValueChanged<SideBarName>? onSelect;

  static const _groupGap = SizedBox(height: 16);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // values shown on the rows, written on other pages
    ref.watch(settingsRevisionProvider);
    final theme = MiruSettings.getSettingSync<String>(SettingKey.theme);
    final scroll = useScrollController();

    // section = child route, so back pops to this list
    FTile section(SideBarName name, {String? now}) => FTile(
      prefix: Icon(name.icon),
      title: Text(name.title.i18n),
      details: now == null ? null : Text(now),
      suffix: const Icon(FLucideIcons.chevronRight),
      selected: name == selected,
      // forui marks a selected item, not a selected tile
      style: .delta(
        contentDecoration: .delta([
          if (name == selected)
            .base(.shapeDelta(color: context.theme.colors.secondary)),
        ]),
      ),
      onPress: () => onSelect != null
          ? onSelect!(name)
          : context.push('/settings/general/${name.name}'),
    );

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
                  section(.appearance, now: 'settings.labels.$theme'.i18n),
                  buildLanguageTile(ref, isMobileLayout: true),
                  section(.backup),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.labels.content.name'.i18n),
                children: [
                  section(.extension),
                  buildTmdbKeyTile(isMobileLayout: true),
                  buildNsfwTile(ref, isMobileLayout: true),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.landing.playback'.i18n),
                children: [
                  section(.player),
                  section(.download),
                  section(.proxy, now: _proxyNow()),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('settings.about.name'.i18n),
                children: [
                  buildCheckUpdateTile(ref, () => checkForUpdate(ref, scroll)),
                  buildAutoUpdateTile(isMobileLayout: true),
                  buildLicensesTile(() => context.push('/license')),
                ],
              ),
              _groupGap,
              FTileGroup(
                label: Text('common.advanced'.i18n),
                children: [
                  section(.advanced),
                  section(.network),
                  FTile(
                    prefix: Icon(SideBarName.developer.icon),
                    title: Text(SideBarName.developer.title.i18n),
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
