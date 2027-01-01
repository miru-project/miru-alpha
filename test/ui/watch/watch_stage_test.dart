// The loading view: one line that slides on, and buttons in reach on a small
// phone with large text.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:grpc/grpc.dart';
import 'package:grpc/protos.dart' show DebugInfo;
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
    // real widths: the test font is far wider
    final manifest = await rootBundle.loadStructuredData<List<Object?>>(
      'FontManifest.json',
      (text) async =>
          const JSONMessageCodec().decodeMessage(
                const StringCodec().encodeMessage(text),
              )!
              as List<Object?>,
    );
    for (final family in manifest.cast<Map<Object?, Object?>>()) {
      final loader = FontLoader(family['family']! as String);
      for (final font in (family['fonts']! as List).cast<Map>()) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });

  final meta = ExtensionMeta(
    name: 'ExampleA',
    version: '1',
    author: 't',
    license: 'MIT',
    lang: 'en',
    packageName: 'p',
    webSite: '',
    tags: const [],
    api: 'v2',
    type: ExtensionType.bangumi,
  );
  const refused = WatchFailure(
    .video,
    message: 'm',
    host: 'cdn.example.com',
    answer: '403 Forbidden',
  );

  Future<void> show(
    WidgetTester tester,
    WatchStep step, {
    WatchFailure? failure,
    double width = 412,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale),
        ),
        child: FTheme(
          data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              height: width * 9 / 16,
              child: WatchStage(
                meta: meta,
                episode: 'Episode 2: A name too long for one line of it',
                step: step,
                failure: failure,
                mirrors: [
                  pb.ExtensionMirrorGroup(
                    mirrors: [pb.ExtensionMirror(name: 'A', url: 'a')],
                  ),
                ],
                actions: (onRetry: () {}, onMirror: (_) {}),
                onBack: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('one line slides from step to step, then to the error', (
    tester,
  ) async {
    const fetching = 'Fetching from extension',
        loading = 'Loading video source';
    await show(tester, .extension);
    expect(find.textContaining('Episode 2: A name'), findsOneWidget);
    expect(find.textContaining('ExampleA'), findsOneWidget);
    final at = tester.getTopLeft(find.text(fetching)).dy;
    // waiting: title, name and line together in the middle of the picture
    final back = find.byIcon(FLucideIcons.chevronLeft);
    final heading = find.byType(ExtensionIcon);
    final level = tester.getCenter(back).dy;
    final picture = tester.getRect(find.byType(WatchStage));
    expect(
      (tester.getRect(heading).top +
              tester.getRect(find.text(fetching)).bottom) /
          2,
      moreOrLessEquals(picture.center.dy, epsilon: 6),
    );

    await show(tester, .source);
    await tester.pump(const Duration(milliseconds: 100));
    // the old one leaves upwards, the new one comes from below
    expect(tester.getTopLeft(find.text(fetching)).dy, lessThan(at));
    expect(tester.getTopLeft(find.text(loading)).dy, greaterThan(at));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text(fetching), findsNothing);
    expect(tester.getTopLeft(find.text(loading)).dy, at);

    final waiting = tester.getTopLeft(find.text(loading)).dy;
    await show(tester, .source, failure: refused);
    // slides up from where it was: every frame a little higher, no jump
    final line = find.byType(AnimatedSwitcher);
    await tester.pump();
    var y = tester.getTopLeft(line).dy;
    expect(y, moreOrLessEquals(waiting, epsilon: 3));
    for (var i = 0; i < 28; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final next = tester.getTopLeft(line).dy;
      expect(y - next, inInclusiveRange(0, 8));
      // the icon stays beside it: at most the middle of title and detail
      final icon = tester.getCenter(find.byIcon(FLucideIcons.circleAlert)).dy;
      expect(icon - next, inInclusiveRange(8, 34));
      y = next;
    }
    expect(waiting - y, greaterThan(20));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(loading), findsNothing);
    expect(find.text('Video error'), findsOneWidget);
    // failed: up under the heading
    final head = tester.getRect(heading);
    final title = tester.getRect(find.text('Video error'));
    expect(title.top - head.bottom, inInclusiveRange(4, 20));
    expect(title.left, greaterThan(head.left));
    expect(tester.getCenter(back).dy, level);
    expect(tester.getCenter(heading).dy, level);
  });

  testWidgets('an extension error: shown as it is, copied for its author', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await show(
      tester,
      .extension,
      failure: WatchFailure.of(
        // as the core sends it, its own stack beside
        GrpcError.custom(
          StatusCode.internal,
          'watch example.a: extension code 404: Js exception: '
          "TypeError: Cannot read property 'data' of undefined\n"
          '\tat watch (example.a.js:62:9)\n'
          '\tat <eval>:1:10(3)\n',
          [
            DebugInfo(stackEntries: ['miru-core/pkg/grpc.resultErr(...)']),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Extension error'), findsOneWidget);
    // the icon stands at the middle of the title and the detail
    final title = tester.getRect(find.text('Extension error'));
    final detail = tester.getRect(find.textContaining('TypeError'));
    expect(detail.top, greaterThanOrEqualTo(title.bottom));
    expect(
      tester.getCenter(find.byIcon(FLucideIcons.circleAlert)).dy,
      moreOrLessEquals((title.top + detail.bottom) / 2, epsilon: 1),
    );
    await tester.tap(
      find.text(
        "TypeError: Cannot read property 'data' of undefined\n"
        'at watch (example.a.js:62)',
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(copied!.split('\n'), [
      'ExampleA 1 (p, API v2)',
      'Episode 2: A name too long for one line of it',
      '',
      'Extension error',
      "TypeError: Cannot read property 'data' of undefined",
      '  at watch (example.a.js:62:9)',
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('slow: counts in place and offers a way round', (tester) async {
    await show(tester, .source);
    for (var i = 0; i < WatchStage.slowAfter; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Loading video source · '), findsOneWidget);
    expect(find.text('Switch mirror'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (width, scale) in [(412.0, 1.0), (320.0, 1.0), (320.0, 1.3)]) {
    testWidgets('error at $width, text x$scale: buttons whole and 44 high', (
      tester,
    ) async {
      await show(
        tester,
        .source,
        failure: refused,
        width: width,
        textScale: scale,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      for (final label in ['Retry', 'Switch mirror']) {
        final button = tester.getRect(
          find.ancestor(of: find.text(label), matching: find.byType(FButton)),
        );
        expect(button.height.round(), greaterThanOrEqualTo(44));
        expect(button.bottom, lessThanOrEqualTo(width * 9 / 16));
      }
    });
  }
}
