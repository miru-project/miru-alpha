/// The mobile Settings tab and its section pages, mounted as the app ships
/// them over seeded settings, in the catalog's phone frame.
library;

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_section_view.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

/// Landing list first, then the sections that need no backend.
List<WidgetbookUseCase> settingsMobileUseCases() => [
  for (final name in const <SideBarName>[
    .general,
    .appearance,
    .player,
    .download,
    .proxy,
    .advanced,
  ])
    WidgetbookUseCase(
      name: name == .general ? 'landing' : name.name,
      builder: (context) {
        // read synchronously by the pages
        MiruSettings.seedDefaults();
        return ProviderScope(
          child: PhoneFrame(
            forceDark: true,
            child: MobileSectionView(name: name),
          ),
        );
      },
    ),
];
