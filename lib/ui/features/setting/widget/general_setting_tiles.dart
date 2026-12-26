import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/app_update_provider.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_input_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_radios_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/update_status_icon.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

// One definition per general setting: desktop pane + mobile landing.

const _themeEntries = [
  RadioTileEntry(
    value: 'system',
    title: 'settings.labels.system',
    icon: FLucideIcons.sunMoon,
  ),
  RadioTileEntry(
    value: 'light',
    title: 'settings.labels.light',
    icon: FLucideIcons.sun,
  ),
  RadioTileEntry(
    value: 'dark',
    title: 'settings.labels.dark',
    icon: FLucideIcons.moon,
  ),
];

/// Theme, base colour, accent.
List<FTileMixin> buildAppearanceTiles(
  BuildContext context,
  WidgetRef ref, {
  bool isMobileLayout = false,
}) {
  final c = ref.read(applicationControllerProvider.notifier);
  // stored value = source of truth, picks elsewhere repaint
  final (theme, baseColor, primaryColor) = ref.watch(
    applicationControllerProvider.select(
      (s) => (s.themeText, s.baseColor, s.primaryColor),
    ),
  );
  final light = context.theme.colors.brightness == Brightness.light;
  return [
    SettingsRadiosTile.detailed(
      isMobileLayout: isMobileLayout,
      title: 'settings.labels.theme.name',
      subtitle: 'settings.labels.theme.information',
      value: theme,
      onChanged: c.changeTheme,
      entry: _themeEntries,
    ),
    // palettes: wheel on mobile, menu with swatches on desktop
    SettingsRadiosTile.pinwheel(
      isMobileLayout: isMobileLayout,
      title: 'settings.labels.base_color.name',
      subtitle: 'settings.labels.base_color.information',
      value: baseColor,
      onChanged: c.changeBaseColor,
      entry: [
        for (final name in baseColorNames)
          RadioTileEntry(
            value: name,
            title: 'settings.labels.$name',
            swatch: ThemeUtils.baseColorSwatch(name, light: light),
          ),
      ],
    ),
    SettingsRadiosTile.pinwheel(
      isMobileLayout: isMobileLayout,
      title: 'settings.labels.primary_color.name',
      subtitle: 'settings.labels.primary_color.information',
      value: primaryColor,
      onChanged: c.changePrimaryColor,
      entry: [
        for (final name in primaryColorNames)
          RadioTileEntry(
            value: name,
            title: 'settings.labels.$name',
            swatch: ThemeUtils.primaryColorSwatch(name, light: light),
          ),
      ],
    ),
  ];
}

FTileMixin buildLanguageTile(WidgetRef ref, {bool isMobileLayout = false}) =>
    SettingsRadiosTile.detailed(
      isMobileLayout: isMobileLayout,
      icon: FLucideIcons.languages,
      title: 'settings.labels.language.name',
      subtitle: null,
      value: MiruSettings.getSettingSync<String>(SettingKey.language),
      onChanged: (value) {
        ref.read(applicationControllerProvider.notifier).changeLanguage(value);
        I18nUtils.changeLanguage(value);
      },
      entry: const [
        RadioTileEntry(value: 'en', title: 'settings.labels.en'),
        RadioTileEntry(value: 'zh', title: 'settings.labels.zh'),
      ],
    );

FTileMixin buildTmdbKeyTile({bool isMobileLayout = false}) => SettingsInputTile(
  isMobileLayout: isMobileLayout,
  icon: FLucideIcons.keyRound,
  title: 'settings.labels.tmdb_api_key.name',
  subtitle: 'settings.labels.tmdb_api_key.information',
  initialValue: MiruSettings.getSettingSync<String>(SettingKey.tmdbKey),
  hintText: 'settings.labels.tmdb_api_key.hint',
  onChanged: (value) => MiruSettings.setSettingSync(SettingKey.tmdbKey, value),
);

FTileMixin buildNsfwTile(WidgetRef ref, {bool isMobileLayout = false}) =>
    SettingsToggleTile(
      isMobileLayout: isMobileLayout,
      icon: FLucideIcons.eyeOff,
      title: 'settings.labels.allow_nsfw.name',
      subtitle: 'settings.labels.allow_nsfw.information',
      value: MiruSettings.getSettingSync<bool>(SettingKey.enableNSFW),
      onChanged: (value) {
        MiruSettings.setSettingSync(SettingKey.enableNSFW, '$value');
        // Refilter in place, never invalidate: the extension page stays
        // mounted in its shell branch and would be left empty.
        ref.read(extensionPageProvider.notifier).filter();
        ref.read(extensionViewModelProvider.notifier).refilter();
        ref.read(searchPageProvider.notifier).refilter();
      },
    );

FTileMixin buildPageNumberTile({bool isMobileLayout = false}) =>
    SettingsToggleTile(
      isMobileLayout: isMobileLayout,
      title: 'settings.labels.show_page_number.name',
      subtitle: 'settings.labels.show_page_number.information',
      value: MiruSettings.getSettingSync<bool>(SettingKey.showPageNumber),
      onChanged: (value) =>
          MiruSettings.setSettingSync(SettingKey.showPageNumber, '$value'),
    );

FTileMixin buildAutoUpdateTile({bool isMobileLayout = false}) =>
    SettingsToggleTile(
      isMobileLayout: isMobileLayout,
      icon: FLucideIcons.calendarSync,
      title: 'settings.labels.auto_update.name',
      subtitle: 'settings.labels.auto_update.information',
      value: MiruSettings.getSettingSync<bool>(SettingKey.autoCheckUpdate),
      onChanged: (value) =>
          MiruSettings.setSettingSync(SettingKey.autoCheckUpdate, '$value'),
    );

/// [onPress] checks; the answer is the page's update banner.
FTileMixin buildCheckUpdateTile(WidgetRef ref, VoidCallback onPress) {
  final version = ref.watch(
    appUpdateProvider.select((s) => shortVersion(s.currentVersion)),
  );
  return FTile(
    prefix: const Icon(FLucideIcons.refreshCw),
    title: Text('settings.update.check_now'.i18n),
    details: version.isEmpty ? null : Text(version),
    onPress: onPress,
  );
}

FTileMixin buildLicensesTile(VoidCallback onPress) => FTile(
  prefix: const Icon(FLucideIcons.scale),
  title: Text('common.licenses'.i18n),
  suffix: const Icon(FLucideIcons.chevronRight),
  onPress: onPress,
);

/// Checks for an update and brings the banner on top of [scroll] into view.
void checkForUpdate(WidgetRef ref, ScrollController scroll) {
  ref.read(appUpdateProvider.notifier).checkNow();
  if (!scroll.hasClients) return;
  scroll.animateTo(
    0,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );
}
