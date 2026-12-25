// Mobile detail header: same edges as the other back-arrow pages, and a
// divider that stops on the page gutter.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/core/scaffold/snapsheet_header.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/mobile_detail_header.dart';

void main() {
  final theme = FThemeData(touch: true, colors: FColors.neutralLight);

  Future<void> pump(WidgetTester tester, {bool titleVisible = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: theme,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              height: SnapSheetHeader.tabExtent,
              child: MobileDetailHeader(
                title:
                    'A very long title that cannot fit on one line of a phone',
                meta: _meta,
                detailUrl: 'u',
                titleVisible: titleVisible,
                favorite: FButton.icon(
                  variant: .ghost,
                  onPress: () {},
                  child: const Icon(FLucideIcons.heart, size: 20),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Finder line() => find.byWidgetPredicate(
    (w) => w is ColoredBox && w.color == theme.colors.border,
  );
  double opacityOf(WidgetTester tester, Finder f) => tester
      .widget<AnimatedOpacity>(
        find.ancestor(of: f, matching: find.byType(AnimatedOpacity)).first,
      )
      .opacity;

  testWidgets('edges: arrow 4, title 52, icons end 12 from the side', (
    tester,
  ) async {
    await pump(tester);
    expect(
      tester.getTopLeft(find.byIcon(FLucideIcons.chevronLeft)).dx,
      kPageBackGutter,
    );
    expect(tester.getTopLeft(find.text('Source')).dx, 52);
    // laid out at 18, drawn at 20: a pixel short of the gutter here
    expect(
      tester.getTopRight(find.byIcon(FLucideIcons.heart)).dx,
      closeTo(400 - kPageGutter, 1),
    );
    for (final b in tester.widgetList(find.byType(FButton))) {
      expect(tester.getSize(find.byWidget(b)), const Size(44, 44));
    }
  });

  testWidgets('divider: always there, on the gutter', (tester) async {
    await pump(tester, titleVisible: false);
    final arrow = tester.getRect(find.byIcon(FLucideIcons.chevronLeft));
    expect(line(), findsOneWidget);
    expect(opacityOf(tester, find.text('Source')), 0);

    await pump(tester);
    expect(opacityOf(tester, find.text('Source')), 1);
    final rect = tester.getRect(line());
    expect((rect.left, rect.right), (kPageGutter, 400 - kPageGutter));
    expect(rect.height, 1);
    expect(tester.getRect(find.byIcon(FLucideIcons.chevronLeft)), arrow);
  });
}

final _meta = ExtensionMeta(
  name: 'Source',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'p',
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);
