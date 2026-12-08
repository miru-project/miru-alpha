/// The mobile Settings → General pane, mounted as the app ships it: the
/// real `SettingGeneral` over seeded settings, in the catalog's phone frame.
///
/// The base colour row is the point of this story — on mobile it is the
/// pinwheel tile: a compact row that pops a bottom sheet holding the whole
/// palette as a wheel (swatch beside every name), where a dropdown would
/// hide every colour behind a tap and a popup scroll.
library;

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/setting/setting_general.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

/// The mobile general pane at the phone's own width.
List<WidgetbookUseCase> settingsGeneralMobileUseCases() => [
  WidgetbookUseCase(
    name: 'Settings → General (mobile)',
    builder: (context) {
      // The page reads the settings cache synchronously, so the shipped
      // defaults have to be present before it builds.
      MiruSettings.seedDefaults();
      return ProviderScope(
        child: PhoneFrame(
          forceDark: true,
          child: Scaffold(
            backgroundColor: context.theme.colors.background,
            body: const SettingGeneral(isMobileLayout: true),
          ),
        ),
      );
    },
  ),
];
