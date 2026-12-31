import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/setting_items.dart';

/// Name and icon of a section: phone row, phone page title, desktop nav.
extension SettingsSectionLook on SideBarName {
  String get title => switch (this) {
    .general => 'common.general',
    .appearance => 'settings.labels.appearance.name',
    .extension => 'settings.landing.repos',
    .backup => 'settings.backup.title',
    .player => 'settings.landing.player',
    .download => 'download.page_title',
    .proxy => 'settings.landing.proxy',
    .network => 'settings.landing.core',
    .advanced => 'settings.landing.logs',
    .developer => 'settings.landing.dev_tools',
  };

  IconData get icon => switch (this) {
    .general => FLucideIcons.settings2,
    .appearance => FLucideIcons.palette,
    .extension => FLucideIcons.blocks,
    .backup => FLucideIcons.databaseBackup,
    .player => FLucideIcons.tv,
    .download => FLucideIcons.download,
    .proxy => FLucideIcons.globe,
    .network => FLucideIcons.serverCog,
    .advanced => FLucideIcons.scrollText,
    .developer => FLucideIcons.terminal,
  };
}

/// Desktop nav: the phone list's groups, in its order.
const settingsNavGroups = <(String?, List<SideBarName>)>[
  (null, [.general, .appearance, .extension, .backup]),
  ('settings.landing.playback', [.player, .download, .proxy]),
  ('common.advanced', [.advanced, .network, .developer]),
];
