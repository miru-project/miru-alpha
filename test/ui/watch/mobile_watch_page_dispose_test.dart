import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/ui/features/watch/mobile_watch_page.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _RecordingCast extends DlnaCast {
  int resets = 0;

  @override
  void reset() {
    resets++;
    super.reset();
  }
}

final _light = ThemeUtils.resolveTheme('zinc', 'none').touch;

final _param = WatchParams(
  meta: ExtensionMeta(
    name: 'Test Src',
    version: '1.0.0',
    author: 'test',
    license: 'MIT',
    lang: 'en',
    packageName: 'test.pkg',
    webSite: 'https://example.com',
    description: '',
    tags: const [],
    api: '2',
    type: ExtensionType.bangumi,
  ),
  type: ExtensionType.bangumi,
  url: '',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: 0,
  name: 'Show',
  detailImageUrl: '',
  detailUrl: '',
  savePath: null,
  epGroup: const [],
);

void main() {
  testWidgets('leaving the watch page resets the cast session', (tester) async {
    final cast = _RecordingCast();
    final container = ProviderContainer(
      overrides: [dlnaCastProvider.overrideWith(() => cast)],
    );
    addTearDown(container.dispose);

    // The footer listens like the cast UI does, and outlives the page.
    Widget app({required bool open}) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: _light,
          child: Column(
            children: [
              Expanded(
                child: open
                    ? MobileWatchPage(param: _param)
                    : const SizedBox.shrink(),
              ),
              Consumer(
                builder: (_, ref, _) =>
                    Text('${ref.watch(dlnaCastProvider).castUrl}'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(open: true));
    await tester.pumpWidget(app(open: false));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(cast.resets, 1);
  });
}
