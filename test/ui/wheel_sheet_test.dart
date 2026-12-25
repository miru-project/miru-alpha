// The one wheel sheet behind status, progress, score and settings picks.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/wheel_picker.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

late BuildContext _context;

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(407, 904),
  double scale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: FTheme(
          data: FThemeData(touch: true, colors: FColors.neutralDark),
          child: child!,
        ),
      ),
      home: Builder(
        builder: (context) {
          _context = context;
          return const SizedBox.expand();
        },
      ),
    ),
  );
}

final _wheel = find.byType(ListWheelScrollView);

Future<void> _turn(WidgetTester tester, int rows) async {
  await tester.drag(_wheel, Offset(0, -44.0 * rows));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(I18nStatic.warmUp);

  testWidgets('choice: rows of 44, a tap turns, only the button picks', (
    tester,
  ) async {
    await _pump(tester);
    int? picked;
    final column = WheelColumn.texts(['A', 'B', 'C', 'D']);
    Future<void> open() async {
      picked = null;
      showWheelSheet(
        _context,
        title: 'T',
        column: column,
        initial: 1,
      ).then((v) => picked = v);
      await tester.pumpAndSettle();
    }

    await open();
    expect(tester.widget<ListWheelScrollView>(_wheel).itemExtent, 44);
    await tester.tapAt(tester.getCenter(_wheel) + const Offset(0, 44));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(picked, 2);

    await open();
    await _turn(tester, 1);
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(picked, isNull);
    expect(find.byType(WheelPicker), findsNothing);
  });

  testWidgets('live: applies when it stops, or when closed before', (
    tester,
  ) async {
    await _pump(tester);
    final got = <int>[];
    showLiveWheelSheet(
      _context,
      title: 'T',
      column: WheelColumn.texts(['A', 'B', 'C', 'D']),
      initial: 0,
      onChanged: got.add,
    );
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsNothing);
    await _turn(tester, 1);
    expect(got, [1]);
    await tester.drag(_wheel, const Offset(0, -88));
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(got, [1, 3]);
  });

  testWidgets('number: wheel and field follow each other, up to the total', (
    tester,
  ) async {
    await _pump(tester);
    int? picked;
    showNumberWheelSheet(
      _context,
      title: 'T',
      initial: 4,
      max: 12,
    ).then((v) => picked = v);
    await tester.pumpAndSettle();
    String field() =>
        tester.widget<EditableText>(find.byType(EditableText)).controller.text;
    expect(field(), '4');
    expect(find.text('Out of 12'), findsOneWidget);
    await _turn(tester, 2);
    expect(field(), '6');
    await tester.enterText(find.byType(EditableText), '99');
    await tester.pumpAndSettle();
    expect(field(), '12');
    await tester.enterText(find.byType(EditableText), '');
    await tester.enterText(find.byType(EditableText), '9');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(picked, 9);
  });

  testWidgets('number: no known total, no end at 1000', (tester) async {
    await _pump(tester);
    int? picked;
    Future<void> open(int initial) async {
      showNumberWheelSheet(
        _context,
        title: 'T',
        initial: initial,
        max: null,
      ).then((v) => picked = v);
      await tester.pumpAndSettle();
    }

    await open(1122);
    await _turn(tester, 1);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(picked, 1123);
    await open(4);
    await tester.enterText(find.byType(EditableText), '2500');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(picked, 2500);
  });

  testWidgets('keyboard up, 2× text, on its side: nothing overflows', (
    tester,
  ) async {
    for (final (size, scale, keyboard) in [
      (const Size(320, 640), 2.0, 0.0),
      (const Size(904, 407), 1.0, 0.0),
      (const Size(407, 904), 1.0, 320.0),
    ]) {
      await _pump(tester, size: size, scale: scale);
      showNumberWheelSheet(_context, title: 'T', initial: 4, max: 12);
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$size $scale');
      expect(
        tester.getRect(find.text('Save')).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
    }
  });
}
