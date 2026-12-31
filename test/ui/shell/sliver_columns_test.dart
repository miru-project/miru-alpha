import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/ui/core/scroll_view/sliver_columns.dart';

void main() {
  Future<void> pump(WidgetTester tester, double width) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          height: 400,
          child: CustomScrollView(
            slivers: [
              SliverColumns(
                gap: 8,
                itemCount: 3,
                itemBuilder: (_, i) => SizedBox(height: 40, child: Text('$i')),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('one column on a phone, two once there is room', (tester) async {
    await pump(tester, 412);
    expect(tester.getTopLeft(find.text('1')), const Offset(0, 40));

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.reset);
    await pump(tester, 1000);
    expect(tester.getTopLeft(find.text('1')), const Offset(504, 0));
    expect(tester.getTopLeft(find.text('2')), const Offset(0, 40));
  });
}
