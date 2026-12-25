import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/ui/features/setting/setting_network.dart';
import 'package:miru_alpha/ui/features/setting/setting_general.dart';
import 'package:miru_alpha/ui/features/main_page/desktop_sidebar.dart'
    show SafeFSidebar;

import 'package:miru_alpha/ui/features/setting/views/mobile_section_view.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_settings_view.dart';

import 'setting_extension.dart';
import 'setting_log.dart';
import 'setting_player.dart';
import 'setting_download.dart';

import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/provider/dev_tool_provider.dart';
import 'package:miru_alpha/model/setting_items.dart';

/// The desktop settings sections that render real content — shared by the
/// settings dialog nav and the deep-link page sidebar.
const settingsSections = <(SideBarName, String, IconData)>[
  (SideBarName.general, 'common.general', FLucideIcons.menu),
  (SideBarName.extension, 'settings.extension.name', FLucideIcons.blocks),
  (SideBarName.player, 'settings.player.name', FLucideIcons.tv),
  (SideBarName.network, 'settings.miru_core.name', FLucideIcons.serverCog),
  (SideBarName.download, 'download.page_title', FLucideIcons.download),
  (SideBarName.advanced, 'settings.logging.name', FLucideIcons.scrollText),
  (SideBarName.developer, 'common.developer', FLucideIcons.code),
];

/// One settings section's content pane (desktop dialog + deep-link page).
class SettingsSectionBody extends ConsumerWidget {
  const SettingsSectionBody({super.key, required this.name});

  final SideBarName name;

  /// Desktop-only host (dialog + deep-link page): the section lists carry no
  /// side padding of their own (mobile pages get it from their shell), so
  /// the cards ran flush into the pane's right edge.
  static const _sideInset = 16.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _sideInset),
    child: _section(context, ref),
  );

  Widget _section(BuildContext context, WidgetRef ref) {
    switch (name) {
      // appearance / proxy: own pages on mobile only
      case SideBarName.general || SideBarName.appearance:
        return SettingScaffold(
          title: 'common.general'.i18n,
          child: SettingGeneral(),
        );
      case SideBarName.extension:
        return SettingScaffold(
          title: 'settings.extension.name'.i18n,
          child: SettingExtension(),
        );
      case SideBarName.player:
        return SettingScaffold(
          title: 'settings.player.name'.i18n,
          child: SettingPlayer(),
        );
      case SideBarName.network || SideBarName.proxy:
        return SettingNetwork();
      case SideBarName.advanced:
        return SettingScaffold(
          title: 'settings.logging.name'.i18n,
          child: SettingLog(),
        );
      case SideBarName.download:
        return SettingScaffold(
          title: 'download.page_title'.i18n,
          child: const SettingDownload(),
        );
      case SideBarName.developer:
        return SettingScaffold(
          title: 'common.developer'.i18n,
          child: Column(
            children: [
              OutterCard(
                title: 'common.developer'.i18n,
                child: SettingPressTile(
                  isMobileLayout: false,
                  title: 'common.developer'.i18n,
                  subtitle: 'Open DevTools for JS extensions',
                  prefix: Icon(FLucideIcons.terminal),
                  onPress: () => ref.read(devToolProvider.notifier).toggle(),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// Settings route page: phone landing list / section, or the desktop shell.
class SettingPage extends StatelessWidget {
  const SettingPage({super.key, required this.selected});
  final SideBarName selected;

  @override
  Widget build(BuildContext context) => selected != SideBarName.general
      ? MobileSectionView(name: selected)
      : PlatformWidget(
          mobileWidget: const MobileSettingsView(),
          desktopWidget: MiruScaffold.desktop(
            desktopBody: _DesktopSettingsBody(selected: selected),
          ),
        );
}

/// Desktop settings shell for the deep-link routes: the header gear opens the
/// settings DIALOG (primary UX); this page remains the `/settings/<name>`
/// fallback with its own section sidebar + content pane.
class _DesktopSettingsBody extends StatelessWidget {
  const _DesktopSettingsBody({required this.selected});

  final SideBarName selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Row(
      crossAxisAlignment: .stretch,
      children: [
        SafeFSidebar(
          width: 200,
          header: Padding(
            padding: .symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'common.settings'.i18n,
                  style: context.theme.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FDivider(
                  style: FDividerStyleDelta.delta(
                    padding: EdgeInsetsGeometryDelta.value(.only(bottom: 5)),
                  ),
                ),
              ],
            ),
          ),
          children: [
            FSidebarGroup(
              label: const SizedBox.shrink(),
              children: [
                for (final (name, labelKey, icon) in settingsSections)
                  FSidebarItem(
                    selected: selected == name,
                    icon: Icon(icon),
                    label: Text(labelKey.i18n),
                    // Desktop deep-links to the CHILD route: the sidebar item
                    // is a section switch inside one page, and the child route
                    // is what the deep-link URL names.
                    onPress: () => context.go('/settings/general/${name.name}'),
                  ),
              ],
            ),
          ],
        ),
        Container(width: 1, color: colors.border),
        Expanded(child: SettingsSectionBody(name: selected)),
      ],
    );
  }
}
