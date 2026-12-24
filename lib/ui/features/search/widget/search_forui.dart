import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// `key` for counts other than one, `key_one` for exactly one.
String searchPlural(String key, int count) => count == 1 ? '${key}_one' : key;

/// Mobile search page gutter: the favorites page's measured edge (grid
/// 7.4, field 9.5 logical), owner's call (16 read as too loose).
/// Global search results only; other pages use kPageGutter.
const double kSearchGutter = 8;

/// Inner gutter of the filter sheets (a separate surface, not the page).
const double kSearchSheetGutter = 16;

/// [SearchHeader] height: 8 + 44 (action / field) + 8, plus 2 slack.
const double kSearchHeaderExtent = 62;

/// forui style deltas used by the mobile search pages. Each changes a stock
/// forui part only for the measured reason in its comment.
abstract final class SearchDeltas {
  /// no outer padding: the back glyph lands at 11 (forui action pad, the
  /// closest it gets to the 8 gutter) and the title/field ends 10 from the
  /// edge (title pad 10); default pagePadding is h12.
  static const header = FHeaderStyleDelta.delta(
    padding: .value(EdgeInsets.fromLTRB(0, 8, 0, 8)),
  );

  /// stock clear button is ghost.sm = 40 (< 44 touch floor).
  static const field = FTextFieldStyleDelta.delta(
    clearButtonStyle: .delta(
      iconContentStyle: .delta(
        constraints: BoxConstraints(minWidth: 44, minHeight: 44),
      ),
    ),
  );

  /// tabs: 36 -> 44 touch floor; no built-in gap (content is slivers);
  /// selected segment gets a mutedForeground edge: its default fill is
  /// ~1.1:1 (light) / 1.34:1 (dark) on the track.
  static FTabsStyleDelta tabs(BuildContext context) {
    final t = context.theme;
    return .delta(
      minHeight: 44,
      spacing: 0,
      indicatorDecoration: .value(
        ShapeDecoration(
          color: t.colors.background,
          shape: RoundedSuperellipseBorder(
            borderRadius: t.style.borderRadius.md,
            side: BorderSide(
              color: t.colors.mutedForeground,
              width: t.style.borderWidth,
            ),
          ),
        ),
      ),
    );
  }

  /// tile with a 44 icon-button suffix: 14.5 + 44 + 14.5 = 73 -> 48 rows;
  /// end 0 puts the glyph on the chevron column.
  static const compactSuffixTile = FItemStyleDelta.delta(
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(15, 2, 0, 2)),
    ),
  );

  /// shelf header: content on the gutter so the avatar lines up with the
  /// rail below (default inset 14); v 8 keeps it with its own rail.
  static const flushItem = FItemStyleDelta.delta(
    padding: .value(EdgeInsets.zero),
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(0, 8, 0, 8)),
      unsuffixedPadding: .value(EdgeInsets.symmetric(vertical: 8)),
    ),
  );

  /// flush + a 44 button suffix kept at a 48 row.
  static const flushCompactItem = FItemStyleDelta.delta(
    padding: .value(EdgeInsets.zero),
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(0, 2, 0, 2)),
    ),
  );

  /// destructive alert body in foreground: a red paragraph shouts; red
  /// stays on icon + title.
  static FAlertStyleDelta alertBody(BuildContext context) =>
      .delta(subtitleTextStyle: .delta(color: context.theme.colors.foreground));
}

/// Mobile search top bar: FHeader.nested + FHeaderAction.back, so every
/// search page has the same back glyph at the same x. [title] is a text or
/// a field (fills the space between the actions).
class SearchHeader extends StatelessWidget {
  const SearchHeader({
    super.key,
    required this.onBack,
    this.title = const SizedBox(),
    this.suffixes = const [],
  });

  final VoidCallback onBack;
  final Widget title;
  final List<Widget> suffixes;

  @override
  Widget build(BuildContext context) => MediaQuery.removePadding(
    // the scaffold already places header slivers below the status bar
    context: context,
    removeTop: true,
    child: FHeader.nested(
      style: SearchDeltas.header,
      // start-aligned with or without actions: one title x on every page
      titleAlignment: AlignmentDirectional.centerStart,
      prefixes: [FHeaderAction.back(onPress: onBack)],
      suffixes: suffixes,
      title: title,
    ),
  );
}
