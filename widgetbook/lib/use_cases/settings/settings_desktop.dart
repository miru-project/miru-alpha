/// The desktop settings dialog, opened by the app's own function over seeded
/// settings, on an empty window.
library;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/features/setting/settings_dialog.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

List<WidgetbookUseCase> settingsDesktopUseCases() => [
  for (final dark in const [true, false])
    WidgetbookUseCase(
      name: dark ? 'dialog dark' : 'dialog light',
      builder: (context) {
        // read synchronously by the panes; cache only, never written
        MiruSettings.seedDefaultsForTest({
          SettingKey.theme: dark ? 'dark' : 'light',
          SettingKey.proxyList:
              '{http://10.0.0.2:3000, socks5://127.0.0.1:1080}',
          SettingKey.proxy: 'http://10.0.0.2:3000',
        });
        final theme = dark ? MiruThemes.zinc.dark : MiruThemes.zinc.light;
        return ProviderScope(
          overrides: [
            extensionRepoProvider.overrideWith((ref) async => _repos),
          ],
          child: FTheme(
            data: theme.desktop,
            child: Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => const _Window()),
            ),
          ),
        );
      },
    ),
];

final _repos = [
  RepoConfig(
    id: 1,
    name: 'Official Repo',
    link: 'https://miru-repo.0n0.dev/index.json',
  ),
  RepoConfig(
    id: 2,
    name: 'Mirror',
    link: 'https://example.com/miru/index.json',
  ),
];

class _Window extends HookWidget {
  const _Window();

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showSettingsDialog(context);
      });
      return null;
    }, const []);
    return ColoredBox(color: context.theme.colors.background);
  }
}
