// Tab titles: same x, y and size on every tab, so switching tabs never
// moves the heading.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/core/scaffold/snapsheet_header.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/media_type_tabs.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_top_bar.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';

class _Connection extends BackendConnection {
  _Connection(this.online);
  final bool online;

  @override
  Future<void> build() async {
    if (!online) await Completer<void>().future;
  }
}

void main() {
  final theme = FThemeData(touch: true, colors: FColors.neutralLight);

  /// Title paragraph's origin, line height and font size.
  Future<(Offset, double, double?)> measure(
    WidgetTester tester,
    Widget bar, {
    required double extent,
    bool scaffoldPad = false,
    bool online = true,
    String text = 'Title',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          backendConnectionProvider.overrideWith(() => _Connection(online)),
        ],
        child: MaterialApp(
          home: FTheme(
            data: theme,
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: scaffoldPad ? kPageGutter : 0,
                ),
                child: SizedBox(height: extent, child: bar),
              ),
            ),
          ),
        ),
      ),
    );
    // connection resolves, then the slide runs
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final title = find.text(text);
    final paragraph = tester.renderObject<RenderBox>(
      find.descendant(of: title, matching: find.byType(RichText)),
    );
    return (
      paragraph.localToGlobal(Offset.zero),
      paragraph.size.height,
      tester.widget<Text>(title).style?.fontSize,
    );
  }

  testWidgets('every tab title starts at the same point, same size', (
    tester,
  ) async {
    const tab = SnapSheetHeader.tabExtent;
    final favorite = await measure(
      tester,
      SnapSheetHeader(
        title: 'Title',
        padding: const EdgeInsets.fromLTRB(kPageGutter, 0, kPageGutter, 10),
        suffix: [MediaTypeTabs(selected: null, onChanged: (_) {})],
      ),
      extent: tab,
    );
    expect(favorite.$1.dx, kPageGutter);

    final home = await measure(
      tester,
      const HomeTopBar(),
      extent: HomeTopBar.extent,
      text: 'common.home',
    );
    final search = await measure(
      tester,
      const SearchPageTitle(title: 'Title'),
      extent: kSearchTitleExtent,
      scaffoldPad: true,
    );
    final settings = await measure(
      tester,
      const SnapSheetHeader(
        title: 'Title',
        padding: EdgeInsets.only(bottom: SnapSheetHeader.tabBottom),
      ),
      extent: tab,
      scaffoldPad: true,
    );
    expect(
      {'home': home, 'search': search, 'settings': settings},
      {'home': favorite, 'search': favorite, 'settings': favorite},
    );
  });

  testWidgets('home shows the connecting line without overflow', (
    tester,
  ) async {
    await measure(
      tester,
      const HomeTopBar(),
      extent: HomeTopBar.extent,
      online: false,
      text: 'common.connecting',
    );
  });
}
