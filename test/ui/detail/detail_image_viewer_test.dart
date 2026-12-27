import 'dart:ui' as ui;

import 'package:extended_image/extended_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_image_viewer.dart';
import 'package:miru_alpha/utils/http/request.dart';

const _url = 'https://example.invalid/cover.png';

/// A 2:3 cover, already in the image cache.
Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
    return recorder.endRecording().toImage(200, 300);
  });
  final provider = ExtendedNetworkImageProvider(
    MiruRequest.proxyUrl(_url).toString(),
    cache: true,
    retries: 1,
  );
  final key = await provider.obtainKey(ImageConfiguration.empty);
  PaintingBinding.instance.imageCache.putIfAbsent(
    key,
    () => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image!))),
  );
  addTearDown(PaintingBinding.instance.imageCache.clear);
  await tester.pumpWidget(
    MaterialApp(
      builder: (_, child) => FTheme(
        data: FThemeData(touch: true, colors: FColors.neutralDark),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Center(
          child: GestureDetector(
            onTap: () => showDetailImage(context, _url),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  expect(find.byType(AspectRatio), findsOneWidget);
}

double _scale(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .getMaxScaleOnAxis();

final _viewer = find.byType(DetailImageViewer);

Future<void> _doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(
    () => MiruRequest.proxyBaseUrl = Uri.parse('http://127.0.0.1:1/proxy/'),
  );

  testWidgets('a tap beside the art closes without the double-tap wait', (
    tester,
  ) async {
    await _open(tester);
    await tester.tapAt(const Offset(200, 40));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 210));
    await tester.pump();
    expect(_viewer, findsNothing);
  });

  testWidgets('a tap on the art closes, the page under it stays', (
    tester,
  ) async {
    await _open(tester);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(const Duration(milliseconds: 310));
    await tester.pumpAndSettle();
    expect(_viewer, findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('double-tap zooms in and out; zoomed drags pan', (tester) async {
    await _open(tester);
    await _doubleTap(tester, const Offset(250, 400));
    expect(_scale(tester), closeTo(2.5, 0.01));

    await tester.dragFrom(const Offset(200, 400), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(_viewer, findsOneWidget);

    await _doubleTap(tester, const Offset(200, 400));
    expect(_scale(tester), closeTo(1, 0.01));
  });

  testWidgets('pinch zooms', (tester) async {
    await _open(tester);
    final a = await tester.startGesture(const Offset(180, 400));
    final b = await tester.startGesture(const Offset(220, 400), pointer: 9);
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-15, 0));
      await b.moveBy(const Offset(15, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(_viewer, findsOneWidget);
    expect(_scale(tester), greaterThan(1.5));
  });

  testWidgets('a long pull closes, a short one springs back', (tester) async {
    await _open(tester);
    final start = tester.getCenter(find.byType(AspectRatio));
    await tester.timedDragFrom(
      start,
      const Offset(0, 80),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(_viewer, findsOneWidget);
    expect(
      tester.getCenter(find.byType(AspectRatio)),
      offsetMoreOrLessEquals(start, epsilon: 0.01),
    );

    await tester.timedDragFrom(
      start,
      const Offset(0, 220),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(_viewer, findsNothing);
  });
}
