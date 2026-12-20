/// Search (mockup) v3: forui-native mobile search screens.
///
/// Rule: stock forui parts first. A part is adjusted only through forui's own
/// style deltas / theme, and only for a measured reason (see `_Deltas`).
/// Nothing forui already ships is re-implemented; posters are composed from
/// FTappable + typography tokens because forui has no media card.
///
/// Spacing ladder (.agents/design/spacing_alignment.md): gutter 16,
/// vertical 4/8/16/24, 24 between sections, 8 header -> content.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

WidgetbookFolder buildSearchMockupFolder() {
  // 844 tall: fits the 900 px catalog viewport, so captures are 1:1
  Widget phone(Widget child, {bool dark = false, bool stress = false}) =>
      PhoneFrame(
        forceDark: dark,
        width: stress ? 320 : 412,
        height: 844,
        child: _Proposed(
          child: FToaster(child: stress ? _Stress(child: child) : child),
        ),
      );

  return WidgetbookFolder(
    name: 'Search (mockup)',
    children: [
      WidgetbookComponent(
        name: 'GlobalSearch',
        useCases: [
          WidgetbookUseCase(
            name: 'Idle (scope + recents)',
            builder: (context) =>
                phone(const _GlobalSearchFlow(stage: _Stage.idle)),
          ),
          WidgetbookUseCase(
            name: 'Idle, removed one (undo toast)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.idle, demo: _Demo.toast),
            ),
          ),
          WidgetbookUseCase(
            name: 'Idle, clear history (confirm)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.idle, demo: _Demo.confirm),
            ),
          ),
          WidgetbookUseCase(
            name: 'Typing (suggestions)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.typing, query: 'frie'),
            ),
          ),
          WidgetbookUseCase(
            name: 'Stress 320dp x1.3 text (idle)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.idle),
              stress: true,
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'GlobalSearchResults',
        useCases: [
          WidgetbookUseCase(
            name: 'All results (loading, 2 failed)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.results, query: 'Frieren'),
            ),
          ),
          WidgetbookUseCase(
            name: 'By source (shelves)',
            builder: (context) => phone(
              const _GlobalSearchFlow(
                stage: _Stage.results,
                query: 'Frieren',
                initialTab: 1,
              ),
            ),
          ),
          WidgetbookUseCase(
            name: 'Done, no results',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.empty, query: 'zzqx'),
            ),
          ),
          WidgetbookUseCase(
            name: 'All results (dark)',
            builder: (context) => phone(
              const _GlobalSearchFlow(stage: _Stage.results, query: 'Frieren'),
              dark: true,
            ),
          ),
          WidgetbookUseCase(
            name: 'Stress 320dp x1.3 text',
            builder: (context) => phone(
              const _GlobalSearchFlow(
                stage: _Stage.results,
                query: 'Frieren',
                initialTab: 1,
              ),
              stress: true,
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'SourceFilters',
        useCases: [
          for (final (name, demo) in const [
            ('Chip row, nothing set', _FilterDemo.none),
            ('Chip row, 3 set', _FilterDemo.set),
            ('Genre chip -> sheet (many options)', _FilterDemo.genreSheet),
            ('Status chip -> sheet (few options)', _FilterDemo.statusSheet),
            ('Author chip -> sheet (text)', _FilterDemo.authorSheet),
            ('Genre chip -> dialog (comparison)', _FilterDemo.genreDialog),
            ('Filters button -> all-filters sheet', _FilterDemo.allSheet),
          ])
            WidgetbookUseCase(
              name: name,
              builder: (context) => phone(
                _FilterPage(
                  demo: demo,
                  // pickers sit on the chosen layout; chip-row stories stay A
                  layout: demo == _FilterDemo.none || demo == _FilterDemo.set
                      ? _FilterLayout.rowLarge
                      : _FilterLayout.headerCompact,
                ),
              ),
            ),
          for (final (name, layout, demo) in const [
            (
              'B compact chips + header Filters, 3 set',
              _FilterLayout.headerCompact,
              _FilterDemo.set,
            ),
            (
              'B compact chips + header Filters, none',
              _FilterLayout.headerCompact,
              _FilterDemo.none,
            ),
            (
              'C compact chips + row Filters, 3 set',
              _FilterLayout.rowCompact,
              _FilterDemo.set,
            ),
          ])
            WidgetbookUseCase(
              name: name,
              builder: (context) =>
                  phone(_FilterPage(demo: demo, layout: layout)),
            ),
          for (final (name, demo) in const [
            ('X 10 filters, 4 set (chip row)', _FilterDemo.bigSet),
            ('X Tags 240 (multi, search)', _FilterDemo.tagsSheet),
            ('X Tags 240 searching "ro"', _FilterDemo.tagsQuery),
            ('X Studio 150 (single, tap = pick)', _FilterDemo.studioSheet),
            ('X Episodes (range)', _FilterDemo.rangeSheet),
            ('X Year range (default 2000-2026)', _FilterDemo.yearSheet),
            ('X Filters index (10 filters)', _FilterDemo.bigAll),
            ('X Filters index -> Tags (in-sheet)', _FilterDemo.bigAllDrill),
          ])
            WidgetbookUseCase(
              name: name,
              builder: (context) => phone(
                _FilterPage(
                  demo: demo,
                  layout: _FilterLayout.headerCompact,
                  big: true,
                ),
              ),
            ),
          for (final (name, fixture, demo) in const [
            ('D normal: nothing set', _Fixture.big, _FilterDemo.none),
            (
              'D normal: 4 set (removable chips)',
              _Fixture.big,
              _FilterDemo.bigSet,
            ),
            ('D normal: menu open', _Fixture.big, _FilterDemo.menuOpen),
            (
              'D normal: menu from Year chip',
              _Fixture.big,
              _FilterDemo.menuYear,
            ),
            ('D edge: no filters', _Fixture.none, _FilterDemo.bigSet),
            ('D edge: no filters, menu', _Fixture.none, _FilterDemo.menuOpen),
            ('D edge: one filter, menu', _Fixture.one, _FilterDemo.menuOpen),
            ('D edge: all 10 set', _Fixture.allSet, _FilterDemo.bigSet),
            ('D edge: all 10 set, menu', _Fixture.allSet, _FilterDemo.menuOpen),
            ('D edge: long labels', _Fixture.longLabels, _FilterDemo.bigSet),
            (
              'D edge: long labels, menu',
              _Fixture.longLabels,
              _FilterDemo.menuOpen,
            ),
            (
              'D edge: min unmet / max reached',
              _Fixture.limits,
              _FilterDemo.menuOpen,
            ),
            (
              'D edge: range min == max',
              _Fixture.zeroSpan,
              _FilterDemo.menuOpen,
            ),
          ])
            WidgetbookUseCase(
              name: name,
              builder: (context) => phone(
                _FilterPage(
                  demo: demo,
                  layout: _FilterLayout.menu,
                  fixture: fixture,
                ),
              ),
            ),
          WidgetbookUseCase(
            name: 'D edge: stress 320dp x1.3 (4 set)',
            builder: (context) => phone(
              const _FilterPage(
                demo: _FilterDemo.bigSet,
                layout: _FilterLayout.menu,
                fixture: _Fixture.big,
              ),
              stress: true,
            ),
          ),
          WidgetbookUseCase(
            name: 'D edge: stress 320dp x1.3, menu',
            builder: (context) => phone(
              const _FilterPage(
                demo: _FilterDemo.menuOpen,
                layout: _FilterLayout.menu,
                fixture: _Fixture.big,
              ),
              stress: true,
            ),
          ),
          WidgetbookUseCase(
            name: 'D edge: dark, menu',
            builder: (context) => phone(
              const _FilterPage(
                demo: _FilterDemo.menuOpen,
                layout: _FilterLayout.menu,
                fixture: _Fixture.big,
              ),
              dark: true,
            ),
          ),
          WidgetbookUseCase(
            name: 'B stress 320dp x1.3 text (3 set)',
            builder: (context) => phone(
              const _FilterPage(
                demo: _FilterDemo.set,
                layout: _FilterLayout.headerCompact,
              ),
              stress: true,
            ),
          ),
          WidgetbookUseCase(
            name: 'Stress 320dp x1.3 text (3 set)',
            builder: (context) =>
                phone(const _FilterPage(demo: _FilterDemo.set), stress: true),
          ),
          WidgetbookUseCase(
            name: 'Genre sheet (dark)',
            builder: (context) => phone(
              const _FilterPage(
                demo: _FilterDemo.genreSheet,
                layout: _FilterLayout.headerCompact,
              ),
              dark: true,
            ),
          ),
        ],
      ),
      WidgetbookComponent(
        name: 'SourceSearchResults',
        useCases: [
          WidgetbookUseCase(
            name: 'One source, 2 filters',
            builder: (context) => phone(const _SourceResults()),
          ),
          WidgetbookUseCase(
            name: 'Stress 320dp x1.3 text',
            builder: (context) => phone(const _SourceResults(), stress: true),
          ),
        ],
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// theme fix + stress wrapper
// ---------------------------------------------------------------------------

/// Light-theme fix (theme, not component): muted/secondary back below the
/// tinted background, mutedForeground >= 4.5:1. No-op in dark.
class _Proposed extends StatelessWidget {
  const _Proposed({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors;
    if (c.brightness == Brightness.dark) return child;
    final surface = Color.lerp(c.background, c.border, 0.5)!;
    return FTheme(
      data: FThemeData(
        touch: true,
        colors: c.copyWith(
          muted: surface,
          secondary: surface,
          mutedForeground: const Color(0xFF66666F),
          // e7000b is 4.26:1 on the tinted bg (alert title, destructive tile)
          destructive: const Color(0xFFC10007),
        ),
      ),
      child: child,
    );
  }
}

class _Stress extends StatelessWidget {
  const _Stress({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: const TextScaler.linear(1.3)),
    child: child,
  );
}

// ---------------------------------------------------------------------------
// layout tokens + the only forui deltas used (each with its reason)
// ---------------------------------------------------------------------------

const double _gutter = 16;

abstract final class _Deltas {
  /// header: back glyph on the 16 edge (4 + 11 action pad), field ends at
  /// 16 (6 + title pad 10). Default pagePadding is h12.
  static const header = FHeaderStyleDelta.delta(
    padding: .value(EdgeInsets.fromLTRB(4, 8, 6, 8)),
  );

  /// tabs: 36 -> 44 touch floor; 16 between bar and views (ladder);
  /// selected segment gets a mutedForeground edge: its default fill is
  /// 1.06:1 (light) / 1.34:1 (dark) on the track, dark labels 2.51:1.
  static FTabsStyleDelta tabs(BuildContext context) {
    final t = context.theme;
    return .delta(
      minHeight: 44,
      spacing: 16,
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

  /// shelf headers: content flush on the gutter so the avatar lines up
  /// with the poster rail below (default inset 14 shifts it to x 30);
  /// v 8 keeps the header with its own rail (12.5 left it 23 px away).
  static const flushItem = FItemStyleDelta.delta(
    padding: .value(EdgeInsets.zero),
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(0, 8, 0, 8)),
      unsuffixedPadding: .value(EdgeInsets.symmetric(vertical: 8)),
    ),
  );

  /// flush + 44 button suffix kept at a 48 row.
  static const flushCompactItem = FItemStyleDelta.delta(
    padding: .value(EdgeInsets.zero),
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(0, 2, 0, 2)),
    ),
  );

  /// forui's clear button is ghost.sm = 40 (< 44 touch floor).
  static const field = FTextFieldStyleDelta.delta(
    clearButtonStyle: .delta(
      iconContentStyle: .delta(
        constraints: BoxConstraints(minWidth: 44, minHeight: 44),
      ),
    ),
  );

  /// tile with a 44 icon-button suffix: 14.5 + 44 + 14.5 = 73 -> 48 rows;
  /// end 0 puts the glyph on the chevron column (card - 13).
  static const compactSuffixTile = FItemStyleDelta.delta(
    contentStyle: .delta(
      suffixedPadding: .value(EdgeInsetsDirectional.fromSTEB(15, 2, 0, 2)),
    ),
  );
}

/// FAlert.destructive paints the body red (4.26:1 on tinted bg): body ->
/// foreground, red stays on icon + title.
FAlertStyleDelta _alertBody(BuildContext context) =>
    .delta(subtitleTextStyle: .delta(color: context.theme.colors.foreground));

Widget _pad(Widget child, {double h = _gutter}) => Padding(
  padding: EdgeInsets.symmetric(horizontal: h),
  child: child,
);

// ---------------------------------------------------------------------------
// fixtures
// ---------------------------------------------------------------------------

class _Hit {
  const _Hit(this.title, this.meta, this.source, this.seed);
  final String title;
  final String meta;
  final String source;
  final String? seed;
}

enum _SourceState { done, loading, failed, empty }

class _Source {
  const _Source(
    this.name,
    this.kind,
    this.state, {
    this.hits = const [],
    this.reason = '',
  });
  final String name;
  final String kind;
  final _SourceState state;
  final List<_Hit> hits;
  final String reason;
}

const _a = [
  _Hit("Frieren: Beyond Journey's End", 'Ep 28 · 2023', 'ExampleA', 'fr1'),
  _Hit('Frieren Season 2', 'Ep 4 · 2026', 'ExampleA', 'fr2'),
  _Hit('Frieren: Mini Anime', '10 eps · 2024', 'ExampleA', 'fr3'),
  _Hit('Frieren (Dub)', 'Ep 28 · 2023', 'ExampleA', 'fr4'),
];
const _b = [
  _Hit('Sousou no Frieren', 'Ep 28 · 2023', 'ExampleB', 'fr5'),
  _Hit(
    'The Frieren Chronicles: Journey to the Land Where Souls Rest',
    '1 ep · 2024',
    'ExampleB',
    null,
  ),
];
const _c = [
  _Hit("Frieren: Beyond Journey's End", 'Ch 140 · ongoing', 'ExampleC', 'fr7'),
  _Hit('Frieren Anthology', 'Ch 12 · 2025', 'ExampleC', 'fr8'),
  _Hit('Frieren Official Guide', 'Ch 3 · 2024', 'ExampleC', 'fr9'),
];

// done first, then still running, then failed: finishing never moves a
// shelf that is already on screen
const _sources = [
  _Source('ExampleA', 'Anime', _SourceState.done, hits: _a),
  _Source('ExampleC', 'Manga', _SourceState.done, hits: _c),
  _Source('ExampleB', 'Anime', _SourceState.done, hits: _b),
  _Source('ExampleE', 'Novel', _SourceState.loading),
  _Source('ExampleD', 'Anime', _SourceState.failed, reason: 'No reply in 15 s'),
  _Source('ExampleH', 'Manga', _SourceState.failed, reason: 'Site is down'),
  _Source('ExampleF', 'Manga', _SourceState.empty),
  _Source('ExampleG', 'Anime', _SourceState.empty),
];

// arrival order while loading (append-only)
final _arrived = [
  _a[0],
  _c[0],
  _b[0],
  _a[1],
  _a[3],
  _c[1],
  _a[2],
  _b[1],
  _c[2],
];

// ---------------------------------------------------------------------------
// poster (forui has no media card: FTappable + tokens)
// ---------------------------------------------------------------------------

class _Poster extends StatelessWidget {
  const _Poster(this.hit, {this.showSource = false});
  final _Hit hit;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    final radius = t.style.borderRadius.md;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(color: c.muted, borderRadius: radius),
      child: Center(
        child: Icon(FLucideIcons.image, size: 24, color: c.mutedForeground),
      ),
    );
    return FTappable(
      semanticsLabel: '${hit.title}, ${hit.source}',
      onPress: () {},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: hit.seed == null
                ? placeholder
                : ImageWidget(
                    imageUrl: 'https://picsum.photos/seed/${hit.seed}/240/360',
                    fit: BoxFit.cover,
                    borderRadius: 10,
                    loadingChild: placeholder,
                    errChild: placeholder,
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            hit.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.typography.body.xs.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            showSource ? hit.source : hit.meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.typography.body.xs2.copyWith(
              color: c.mutedForeground,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterSkeleton extends StatelessWidget {
  const _PosterSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors.muted;
    final r = context.theme.style.borderRadius.md;
    Widget bar(double f) => FractionallySizedBox(
      widthFactor: f,
      child: Container(
        height: 12,
        decoration: BoxDecoration(color: c, borderRadius: r),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 2 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(color: c, borderRadius: r),
          ),
        ),
        const SizedBox(height: 8),
        bar(0.8),
        const SizedBox(height: 8),
        bar(0.5),
      ],
    );
  }
}

/// 3 columns, 8 between columns, 16 between rows; rows size to content.
Widget _grid(List<Widget> tiles) => Column(
  children: [
    for (var r = 0; r < tiles.length; r += 3) ...[
      if (r > 0) const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = r; i < r + 3; i++) ...[
            if (i > r) const SizedBox(width: 8),
            Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
          ],
        ],
      ),
    ],
  ],
);

double _railHeight(BuildContext context, double width) {
  final t = context.theme.typography.body;
  final s = MediaQuery.textScalerOf(context);
  return width * 3 / 2 +
      8 +
      s.scale(t.xs.fontSize!) * 1.3 * 2 +
      4 +
      s.scale(t.xs2.fontSize!) * 1.4 +
      4;
}

// ---------------------------------------------------------------------------
// header shared by all pages: FHeader.nested + FHeaderAction.back
// ---------------------------------------------------------------------------

Widget _header({
  required VoidCallback onBack,
  Widget title = const SizedBox(),
  List<Widget> suffixes = const [],
}) => FHeader.nested(
  style: _Deltas.header,
  // start-aligned with or without actions: same title x on every page
  titleAlignment: AlignmentDirectional.centerStart,
  prefixes: [FHeaderAction.back(onPress: onBack)],
  suffixes: suffixes,
  title: title,
);

Widget _searchField(
  TextEditingController controller, {
  String hint = 'Search all sources',
  bool autofocus = false,
  ValueChanged<String>? onSubmit,
}) => FTextField(
  style: _Deltas.field,
  control: FTextFieldControl.managed(controller: controller),
  hint: hint,
  autofocus: autofocus,
  maxLines: 1,
  textInputAction: TextInputAction.search,
  clearable: (v) => v.text.isNotEmpty,
  onSubmit: onSubmit,
  prefixBuilder: (context, style, variants) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
    child: Icon(
      FLucideIcons.search,
      size: 18,
      color: context.theme.colors.mutedForeground,
    ),
  ),
);

// ---------------------------------------------------------------------------
// global search flow
// ---------------------------------------------------------------------------

enum _Stage { idle, typing, results, empty }

class _GlobalSearchFlow extends HookWidget {
  const _GlobalSearchFlow({
    required this.stage,
    this.query = '',
    this.initialTab = 0,
    this.demo = _Demo.none,
  });
  final _Demo demo;
  final _Stage stage;
  final String query;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: query);
    final text = useValueListenable(controller).text;
    final submitted = useState(
      stage == _Stage.results || stage == _Stage.empty ? query : '',
    );
    final showResults = submitted.value.isNotEmpty && text.trim().isNotEmpty;

    void submit(String v) {
      final q = v.trim();
      if (q.isEmpty) return;
      controller.text = q;
      submitted.value = q;
      FocusManager.instance.primaryFocus?.unfocus();
    }

    final Widget body;
    if (showResults) {
      body = stage == _Stage.empty
          ? _EmptyResults(query: submitted.value)
          : _GlobalResults(initialTab: initialTab);
    } else if (text.trim().isNotEmpty) {
      body = _Suggestions(query: text.trim(), onSubmit: submit);
    } else {
      body = _Idle(onSubmit: submit, demo: demo);
    }

    return ColoredBox(
      color: context.theme.colors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(
              onBack: () => submitted.value = '',
              title: _searchField(
                controller,
                autofocus: stage == _Stage.typing,
                onSubmit: submit,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

enum _Demo { none, toast, confirm }

class _Idle extends HookWidget {
  const _Idle({required this.onSubmit, this.demo = _Demo.none});
  final ValueChanged<String> onSubmit;
  final _Demo demo;

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors;
    final recents = useState(const [
      'Frieren',
      'Berserk',
      'Dungeon Meshi',
      'Blue Lock',
    ]);

    // single remove: no prompt, forui toast with Undo (5 s default)
    void remove(BuildContext context, String q) {
      final before = recents.value;
      recents.value = [...before]..remove(q);
      showFToast(
        context: context,
        title: Text('Removed “$q”'),
        // touch default is topCenter: it covers the field just used and
        // puts Undo out of thumb reach
        alignment: FToastAlignment.bottomCenter,
        suffixBuilder: (context, entry) => FButton(
          variant: .ghost,
          mainAxisSize: .min,
          onPress: () {
            recents.value = before;
            entry.dismiss();
          },
          child: const Text('Undo'),
        ),
      );
    }

    // bulk: one confirm naming the count (house ruling)
    Future<void> clearAll(BuildContext context) async {
      final n = recents.value.length;
      final ok = await showFDialog<bool>(
        context: context,
        builder: (context, style, animation) => MiruDialog(
          animation: animation,
          direction: Axis.vertical,
          title: Text('Clear $n recent searches?'),
          body: const Text('They are removed from this device only.'),
          actions: [
            FButton(
              variant: .destructive,
              onPress: () => Navigator.of(context).pop(true),
              child: Text('Clear $n searches'),
            ),
            FButton(
              variant: .outline,
              onPress: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (ok ?? false) recents.value = const [];
    }

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        switch (demo) {
          case _Demo.toast:
            remove(context, 'Berserk');
          case _Demo.confirm:
            clearAll(context);
          case _Demo.none:
        }
      });
      return null;
    }, const []);

    return ListView(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 32),
      children: [
        FTileGroup(
          label: const Text('Search in'),
          divider: .indented,
          children: [
            FTile(
              prefix: const Icon(FLucideIcons.blocks),
              title: const Text('Sources'),
              details: const Text('All 12'),
              suffix: const Icon(FLucideIcons.chevronRight),
              onPress: () {},
            ),
            FTile(
              prefix: const Icon(FLucideIcons.shapes),
              title: const Text('Content types'),
              details: const Text('All'),
              suffix: const Icon(FLucideIcons.chevronRight),
              onPress: () {},
            ),
          ],
        ),
        if (recents.value.isNotEmpty) ...[
          const SizedBox(height: 24),
          FTileGroup(
            label: const Text('Recent'),
            divider: .indented,
            children: [
              for (final q in recents.value)
                FTile(
                  style: _Deltas.compactSuffixTile,
                  prefix: Icon(FLucideIcons.history, color: c.mutedForeground),
                  title: Text(q),
                  suffix: FButton.icon(
                    variant: .ghost,
                    semanticsLabel: 'Remove $q',
                    onPress: () => remove(context, q),
                    child: Icon(FLucideIcons.x, color: c.mutedForeground),
                  ),
                  onPress: () => onSubmit(q),
                ),
              // bulk + rare: last row of its own list
              FTile(
                variant: .destructive,
                prefix: const Icon(FLucideIcons.trash2),
                title: const Text('Clear search history'),
                onPress: () => clearAll(context),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.query, required this.onSubmit});
  final String query;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors;
    const pool = [
      "Frieren: Beyond Journey's End",
      'Frieren Season 2',
      'Frieren Anthology',
      'Fire Force',
    ];
    final hits = [
      for (final s in pool)
        if (s.toLowerCase().startsWith(query.toLowerCase())) s,
    ];

    Widget completion(String s) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: s.substring(0, query.length),
            style: TextStyle(color: c.mutedForeground),
          ),
          TextSpan(
            text: s.substring(query.length),
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 32),
      children: [
        FTileGroup(
          children: [
            FTile(
              prefix: const Icon(FLucideIcons.search),
              title: Text('Search “$query” in 12 sources'),
              suffix: const Icon(FLucideIcons.cornerDownLeft),
              onPress: () => onSubmit(query),
            ),
          ],
        ),
        if (hits.isNotEmpty) ...[
          const SizedBox(height: 24),
          FTileGroup(
            label: const Text('Suggestions'),
            divider: .indented,
            children: [
              for (final s in hits)
                FTile(
                  prefix: Icon(FLucideIcons.search, color: c.mutedForeground),
                  title: completion(s),
                  onPress: () => onSubmit(s),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// global results
// ---------------------------------------------------------------------------

class _GlobalResults extends StatelessWidget {
  const _GlobalResults({required this.initialTab});
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 32),
      children: [
        // status: count + sort, then progress 8 below; 16 to the tabs
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${_arrived.length} results',
                        style: TextStyle(
                          color: c.foreground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const TextSpan(text: ' · 8 of 12 sources'),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.typography.body.xs.copyWith(
                    color: c.mutedForeground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // sort = pick one value: forui's select, box on the gutter
              SizedBox(
                width: 148,
                child: FSelect<String>(
                  control: const FSelectControl.managed(initial: 'relevance'),
                  items: const {
                    'Relevance': 'relevance',
                    'Latest': 'latest',
                    'Source priority': 'priority',
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const FDeterminateProgress(
          value: 8 / 12,
          semanticsLabel: '8 of 12 sources searched',
        ),
        const SizedBox(height: 16),
        FTabs(
          style: _Deltas.tabs(context),
          control: FTabControl.managed(initial: initialTab),
          children: [
            FTabEntry(
              label: const Text('All results'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FAlert(
                    variant: .destructive,
                    style: _alertBody(context),
                    icon: const Icon(FLucideIcons.circleAlert),
                    title: const Text('2 sources failed'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ExampleD: no reply in 15 s · ExampleH: site is down',
                        ),
                        const SizedBox(height: 8),
                        FButton(
                          variant: .outline,
                          mainAxisSize: .min,
                          prefix: const Icon(FLucideIcons.rotateCw),
                          onPress: () {},
                          child: const Text('Retry 2 sources'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _grid([
                    for (final h in _arrived) _Poster(h, showSource: true),
                    for (var i = 0; i < 3; i++) const _PosterSkeleton(),
                  ]),
                ],
              ),
            ),
            const FTabEntry(label: Text('By source'), child: _BySource()),
          ],
        ),
      ],
    );
  }
}

class _BySource extends StatelessWidget {
  const _BySource();

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    final done = [
      for (final s in _sources)
        if (s.state == _SourceState.done) s,
    ];
    final open = [
      for (final s in _sources)
        if (s.state == _SourceState.loading || s.state == _SourceState.failed)
          s,
    ];
    final empty = [
      for (final s in _sources)
        if (s.state == _SourceState.empty) s,
    ];
    const posterWidth = 112.0;

    Widget avatar(String name) => FAvatar.raw(
      size: 32,
      child: Text(
        name.substring(name.length - 1),
        style: t.typography.body.xs.copyWith(fontWeight: FontWeight.w500),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in done) ...[
          FItem(
            style: _Deltas.flushItem,
            prefix: avatar(s.name),
            title: Text(s.name),
            subtitle: Text('${s.kind} · ${s.hits.length} results'),
            suffix: const Icon(FLucideIcons.chevronRight),
            onPress: () {},
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: _railHeight(context, posterWidth),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: s.hits.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) =>
                  SizedBox(width: posterWidth, child: _Poster(s.hits[i])),
            ),
          ),
          const SizedBox(height: 24),
        ],
        for (final s in open)
          s.state == _SourceState.loading
              ? FItem(
                  style: _Deltas.flushItem,
                  prefix: avatar(s.name),
                  title: Text(s.name),
                  subtitle: Text('${s.kind} · Searching…'),
                  suffix: const FCircularProgress(),
                )
              : FItem(
                  style: _Deltas.flushCompactItem,
                  prefix: Icon(FLucideIcons.circleAlert, color: c.destructive),
                  title: Text(s.name),
                  subtitle: Text('Failed · ${s.reason}'),
                  suffix: FButton(
                    variant: .outline,
                    mainAxisSize: .min,
                    onPress: () {},
                    child: const Text('Retry'),
                  ),
                ),
        const SizedBox(height: 16),
        FAccordion(
          children: [
            FAccordionItem(
              title: Text('No results in ${empty.length} sources'),
              child: Text(
                empty.map((s) => s.name).join(', '),
                style: t.typography.body.xs.copyWith(color: c.mutedForeground),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FLucideIcons.searchX, size: 40, color: c.mutedForeground),
            const SizedBox(height: 16),
            Text(
              'No matches for “$query”',
              textAlign: TextAlign.center,
              style: t.typography.body.md.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              'All 12 sources answered. Check the spelling or try the original title.',
              textAlign: TextAlign.center,
              style: t.typography.body.xs.copyWith(color: c.mutedForeground),
            ),
            const SizedBox(height: 24),
            FButton(
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.pencil),
              onPress: () {},
              child: const Text('Edit search'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// single-source results
// ---------------------------------------------------------------------------

class _SourceResults extends HookWidget {
  const _SourceResults();

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    final controller = useTextEditingController(text: 'Frieren');
    const hits = [..._a, ..._b];
    return ColoredBox(
      color: c.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(
              onBack: () {},
              title: const Text('ExampleA'),
              suffixes: [
                FHeaderAction(
                  icon: const Icon(FLucideIcons.slidersHorizontal),
                  semanticsLabel: 'Filters, 2 active',
                  onPress: () {},
                ),
              ],
            ),
            const SizedBox(height: 8),
            _pad(_searchField(controller, hint: 'Search ExampleA')),
            const SizedBox(height: 8),
            // active filters: each removable, then clear; scrolls if long
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: _gutter),
              child: Row(
                children: [
                  for (final f in const ['Genre: Fantasy', 'Status: Airing'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FButton(
                        variant: .secondary,
                        mainAxisSize: .min,
                        suffix: const Icon(FLucideIcons.x),
                        onPress: () {},
                        child: Text(f),
                      ),
                    ),
                  FButton(
                    variant: .ghost,
                    mainAxisSize: .min,
                    onPress: () {},
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(_gutter, 16, _gutter, 32),
                children: [
                  Text(
                    '${hits.length} results · more loading',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.typography.body.xs.copyWith(
                      color: c.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _grid([
                    for (final h in hits) _Poster(h),
                    for (var i = 0; i < 3; i++) const _PosterSkeleton(),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// single-source filters: chip row -> per-filter sheet (or dialog, compare)
// ---------------------------------------------------------------------------

/// The four kinds extensions declare (extension_filter_view.dart).
enum _FilterKind { single, multi, range, text }

/// How a filter is picked, by kind and option count:
/// list <= 6 · wrap 7-30 short labels · search > 30 (or long labels).
enum _PickerMode { list, wrap, search, range, text }

class _FilterDef {
  const _FilterDef(
    this.key,
    this.title,
    this.kind, {
    this.options = const [],
    this.noun = '',
    this.rangeMin = 0,
    this.rangeMax = 0,
    this.defaultMin,
    this.defaultMax,
    this.unit = '',
    this.minPick = 0,
    this.maxPick = 0,
  });

  /// multi-select limits (proto min / max); 0 = none
  final int minPick;
  final int maxPick;
  final String key;
  final String title;
  final _FilterKind kind;
  final List<String> options;

  /// plural noun for labels: "Apply 3 tags", "Search 240 tags"
  final String noun;

  /// RangeFilter contract (extension_model.proto): int32 bounds + defaults;
  /// wire value = FilterSelectionValue.values ["from", "to"]. Empty here =
  /// the extension default, which the app sends as [defaultMin, defaultMax].
  final int rangeMin;
  final int rangeMax;
  final int? defaultMin;
  final int? defaultMax;
  final String unit;

  int get dMin => defaultMin ?? rangeMin;
  int get dMax => defaultMax ?? rangeMax;

  /// short labels fit a toggle wrap; long ones need full-width rows
  bool get shortLabels => options.every((o) => o.length <= 16);

  _PickerMode get mode => switch (kind) {
    _FilterKind.text => _PickerMode.text,
    _FilterKind.range => _PickerMode.range,
    _ when options.length > 30 => _PickerMode.search,
    _ when options.length <= 6 || !shortLabels => _PickerMode.list,
    _ => _PickerMode.wrap,
  };

  String get plural => noun.isEmpty ? title.toLowerCase() : noun;
}

const _genres = [
  'Action', 'Adventure', 'Comedy', 'Drama', 'Fantasy', 'Horror', //
  'Isekai', 'Mecha', 'Music', 'Mystery', 'Psychological', 'Romance',
  'Sci-Fi', 'Slice of Life', 'Sports', 'Supernatural', 'Thriller', 'Yuri',
];

const _filterDefs = [
  _FilterDef(
    'genre',
    'Genre',
    _FilterKind.multi,
    options: _genres,
    noun: 'genres',
  ),
  _FilterDef(
    'status',
    'Status',
    _FilterKind.single,
    options: ['Airing', 'Finished', 'Upcoming', 'Cancelled'],
  ),
  _FilterDef(
    'year',
    'Year',
    _FilterKind.single,
    options: [
      '2026', '2025', '2024', '2023', '2022', '2021', '2020', '2019', //
      '2018', '2017', '2016', '2015',
    ],
  ),
  _FilterDef('author', 'Author', _FilterKind.text),
  _FilterDef(
    'order',
    'Order',
    _FilterKind.single,
    options: ['Popular', 'Newest'],
  ),
];

// extreme fixture: 10 filters, three with 40-240 options
final _tags = [
  'Amnesia', 'Androids', 'Anti-Hero', 'Archery', 'Assassins', 'Band', //
  'Boarding School', 'Body Swapping', 'Bullying', 'Chosen One', 'Cooking',
  'Cyberpunk', 'Demons', 'Detective', 'Dragons', 'Dungeon', 'Elf',
  'Found Family', 'Gods', 'Gore', 'Heterochromia', 'Idol', 'Kingdom Management',
  'Magic School', 'Martial Arts', 'Mythology', 'Necromancy', 'Ninja',
  'Outer Space', 'Pirates', 'Post-Apocalyptic', 'Robots', 'Rock Music',
  'Romance Subtext', 'Rotoscoping', 'Samurai', 'Survival', 'Time Loop',
  'Time Travel', 'Vampire',
  for (var i = 41; i <= 240; i++) 'Tag ${i.toString().padLeft(3, '0')}',
];
final _studios = [
  'Bones', 'CloverWorks', 'David Production', 'J.C.Staff', 'Kyoto Animation', //
  'Lerche', 'Madhouse', 'MAPPA', 'P.A. Works', 'Production I.G', 'Science SARU',
  'Shaft', 'Studio Ghibli', 'Sunrise', 'Trigger', 'Ufotable', 'White Fox',
  'Wit Studio',
  for (var i = 19; i <= 150; i++) 'Studio ${i.toString().padLeft(3, '0')}',
];
const _languages = [
  'Arabic', 'Bengali', 'Bulgarian', 'Catalan', 'Chinese (Simplified)', //
  'Chinese (Traditional)', 'Croatian', 'Czech', 'Danish', 'Dutch', 'English',
  'Estonian', 'Finnish', 'French', 'German', 'Greek', 'Hebrew', 'Hindi',
  'Hungarian', 'Indonesian', 'Italian', 'Japanese', 'Korean', 'Latvian',
  'Lithuanian', 'Malay', 'Norwegian', 'Persian', 'Polish', 'Portuguese',
  'Romanian', 'Russian', 'Serbian', 'Slovak', 'Spanish', 'Swedish', 'Thai',
  'Turkish', 'Ukrainian', 'Vietnamese',
];

final _bigFilterDefs = [
  const _FilterDef(
    'genre',
    'Genre',
    _FilterKind.multi,
    options: _genres,
    noun: 'genres',
  ),
  _FilterDef('tags', 'Tags', _FilterKind.multi, options: _tags, noun: 'tags'),
  _FilterDef(
    'studio',
    'Studio',
    _FilterKind.single,
    options: _studios,
    noun: 'studios',
  ),
  const _FilterDef(
    'status',
    'Status',
    _FilterKind.single,
    options: ['Airing', 'Finished', 'Upcoming', 'Cancelled'],
  ),
  const _FilterDef(
    'year',
    'Year',
    _FilterKind.range,
    rangeMin: 1966,
    rangeMax: 2026,
    defaultMin: 2000,
    defaultMax: 2026,
  ),
  const _FilterDef(
    'format',
    'Format',
    _FilterKind.multi,
    options: [
      'TV',
      'TV Short',
      'Movie',
      'OVA',
      'ONA',
      'Special',
      'Music',
      'Pilot',
    ],
    noun: 'formats',
  ),
  const _FilterDef(
    'language',
    'Language',
    _FilterKind.single,
    options: _languages,
    noun: 'languages',
  ),
  const _FilterDef(
    'episodes',
    'Episodes',
    _FilterKind.range,
    rangeMin: 1,
    rangeMax: 500,
    unit: 'eps',
  ),
  const _FilterDef('author', 'Author', _FilterKind.text),
  const _FilterDef(
    'order',
    'Order',
    _FilterKind.single,
    options: ['Popular', 'Newest'],
  ),
];

/// Filter catalogue shapes for the D stories (normal + edge cases).
enum _Fixture { big, none, one, longLabels, limits, zeroSpan, allSet }

final _longLabelDefs = [
  const _FilterDef(
    'genre',
    'Genre',
    _FilterKind.multi,
    options: [
      'Action and Adventure with Very Long Name',
      'Romantic Comedy (Workplace, Office Life)',
      'Slice of Life — Countryside Healing Story',
      'Psychological Thriller with Unreliable Narrator',
      'Isekai: Reincarnated as an Item or Building',
      'Supernatural Mystery in a Boarding School',
      'Historical Drama set in the Heian Period',
      'Sports: Amateur Team Climbs to Nationals',
    ],
    noun: 'genres',
  ),
  const _FilterDef(
    'status',
    'Publication status of the original work',
    _FilterKind.single,
    options: ['Currently airing', 'Finished airing', 'Not yet aired'],
  ),
];

final _limitDefs = [
  const _FilterDef(
    'genre',
    'Genre',
    _FilterKind.multi,
    options: _genres,
    noun: 'genres',
    minPick: 1,
  ),
  const _FilterDef(
    'format',
    'Format',
    _FilterKind.multi,
    options: [
      'TV',
      'TV Short',
      'Movie',
      'OVA',
      'ONA',
      'Special',
      'Music',
      'Pilot',
    ],
    noun: 'formats',
    maxPick: 3,
  ),
  _FilterDef(
    'tags',
    'Tags',
    _FilterKind.multi,
    options: _tags,
    noun: 'tags',
    maxPick: 5,
  ),
  const _FilterDef(
    'episodes',
    'Episodes',
    _FilterKind.range,
    rangeMin: 1,
    rangeMax: 500,
    unit: 'eps',
  ),
];

final _zeroSpanDefs = [
  const _FilterDef(
    'season',
    'Season year',
    _FilterKind.range,
    rangeMin: 2024,
    rangeMax: 2024,
  ),
  const _FilterDef(
    'status',
    'Status',
    _FilterKind.single,
    options: ['Airing', 'Finished'],
  ),
];

(List<_FilterDef>, Map<String, Set<String>>) _fixture(_Fixture f) =>
    switch (f) {
      _Fixture.big => (_bigFilterDefs, _bigPreset),
      _Fixture.none => (const <_FilterDef>[], const <String, Set<String>>{}),
      _Fixture.one => ([_bigFilterDefs[3]], const <String, Set<String>>{}),
      _Fixture.longLabels => (
        _longLabelDefs,
        const {
          'genre': {
            'Romantic Comedy (Workplace, Office Life)',
            'Psychological Thriller with Unreliable Narrator',
          },
          'status': {'Not yet aired'},
        },
      ),
      _Fixture.limits => (
        _limitDefs,
        const {
          'format': {'TV', 'Movie', 'OVA'},
        },
      ),
      _Fixture.zeroSpan => (_zeroSpanDefs, const <String, Set<String>>{}),
      _Fixture.allSet => (
        _bigFilterDefs,
        {
          ..._bigPreset,
          'status': {'Airing'},
          'year': {'2005–2010'},
          'format': {'TV', 'Movie'},
          'language': {'Japanese'},
          'author': {'Yamada'},
          'order': {'Newest'},
        },
      ),
    };

enum _FilterDemo {
  none,
  set,
  genreSheet,
  statusSheet,
  authorSheet,
  genreDialog,
  allSheet,
  // extreme fixture
  bigSet,
  tagsSheet,
  tagsQuery,
  studioSheet,
  rangeSheet,
  yearSheet,
  bigAll,
  bigAllDrill,
  menuOpen,
  menuYear,
}

const _presetSelection = <String, Set<String>>{
  'genre': {'Fantasy', 'Adventure', 'Drama'},
  'status': {'Airing'},
  'author': {'Yamada'},
};

const _bigPreset = <String, Set<String>>{
  'genre': {'Fantasy', 'Drama'},
  'tags': {'Found Family', 'Time Travel', 'Robots'},
  'studio': {'Madhouse'},
  'episodes': {'12–26'},
};

/// "Genre" / "Genre: Fantasy" / "Genre: Fantasy +2"
String _chipLabel(_FilterDef def, Set<String> value) {
  if (value.isEmpty) return def.title;
  final ordered = def.options.isEmpty
      ? value.toList()
      : [
          for (final o in def.options)
            if (value.contains(o)) o,
        ];
  final more = ordered.length - 1;
  final unit = def.kind == _FilterKind.range ? ' ${def.unit}' : '';
  return '${def.title}: ${ordered.first}$unit${more > 0 ? ' +$more' : ''}';
}

/// B labels: value only once set ("Adventure +2", "Airing"); text and range
/// keep their name ("Author: Yamada", "Episodes: 12–26 eps").
String _chipValueLabel(_FilterDef def, Set<String> value) {
  if (value.isEmpty ||
      def.kind == _FilterKind.text ||
      def.kind == _FilterKind.range) {
    return _chipLabel(def, value);
  }
  final ordered = [
    for (final o in def.options)
      if (value.contains(o)) o,
  ];
  final more = ordered.length - 1;
  return '${ordered.first}${more > 0 ? ' +$more' : ''}';
}

/// A: 44 FButton chips + Filters in the row; B: compact chips, Filters in
/// the header; C: compact chips + Filters in the row.
enum _FilterLayout { rowLarge, headerCompact, rowCompact, menu }

class _FilterPage extends HookWidget {
  const _FilterPage({
    required this.demo,
    this.layout = _FilterLayout.rowLarge,
    this.big = false,
    this.fixture,
  });
  final _FilterDemo demo;
  final _FilterLayout layout;

  /// D stories: catalogue + preset selection (overrides [big])
  final _Fixture? fixture;

  /// the 10-filter extreme fixture
  final bool big;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    final fx = fixture == null ? null : _fixture(fixture!);
    final defs = fx?.$1 ?? (big ? _bigFilterDefs : _filterDefs);
    final controller = useTextEditingController(text: 'Frieren');
    final selection = useState<Map<String, Set<String>>>(switch (demo) {
      _ when fx != null => demo == _FilterDemo.none ? const {} : fx.$2,
      _FilterDemo.none => const {},
      _ when big => _bigPreset,
      _ => _presetSelection,
    });
    final active = selection.value.values.where((v) => v.isNotEmpty).length;
    const hits = [..._a, ..._b];
    final isB = layout == _FilterLayout.headerCompact;
    // B: set filters first (declaration order within each group); order
    // changes only after an Apply, never while scrolling
    bool isSet(_FilterDef d) => selection.value[d.key]?.isNotEmpty ?? false;
    final chipOrder = isB
        ? [...defs.where(isSet), ...defs.where((d) => !isSet(d))]
        : defs;
    _FilterDef def(String key) => defs.firstWhere((d) => d.key == key);

    void apply(String key, Set<String> value) =>
        selection.value = {...selection.value, key: value};

    Future<void> openOne(
      _FilterDef d, {
      bool dialog = false,
      String query = '',
    }) async {
      final result = dialog
          ? await _showFilterDialog(context, d, selection.value[d.key])
          : await _showFilterSheet(
              context,
              d,
              selection.value[d.key],
              query: query,
            );
      if (result != null) apply(d.key, result);
    }

    // D: the flat filter menu (one sheet, every filter inline, one Apply)
    Future<void> openMenu({String? focus}) async {
      final result = await _showFilterMenu(
        context,
        defs,
        selection.value,
        focus: focus,
      );
      if (result != null) selection.value = result;
    }

    Future<void> openAll({String? drill}) async {
      final result = await _showAllFiltersSheet(
        context,
        defs,
        selection.value,
        drill: drill,
      );
      if (result != null) selection.value = result;
    }

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        switch (demo) {
          case _FilterDemo.genreSheet:
            openOne(def('genre'));
          case _FilterDemo.statusSheet:
            openOne(def('status'));
          case _FilterDemo.authorSheet:
            openOne(def('author'));
          case _FilterDemo.genreDialog:
            openOne(def('genre'), dialog: true);
          case _FilterDemo.allSheet || _FilterDemo.bigAll:
            openAll();
          case _FilterDemo.tagsSheet:
            openOne(def('tags'));
          case _FilterDemo.tagsQuery:
            openOne(def('tags'), query: 'ro');
          case _FilterDemo.studioSheet:
            openOne(def('studio'));
          case _FilterDemo.rangeSheet:
            openOne(def('episodes'));
          case _FilterDemo.yearSheet:
            openOne(def('year'));
          case _FilterDemo.bigAllDrill:
            openAll(drill: 'tags');
          case _FilterDemo.menuOpen:
            openMenu();
          case _FilterDemo.menuYear:
            openMenu(focus: 'year');
          case _FilterDemo.none || _FilterDemo.set || _FilterDemo.bigSet:
        }
      });
      return null;
    }, const []);

    return ColoredBox(
      color: c.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(
              onBack: () {},
              title: const Text('ExampleA'),
              suffixes: [
                if (isB)
                  FHeaderAction(
                    icon: const Icon(FLucideIcons.slidersHorizontal),
                    semanticsLabel: active == 0
                        ? 'Filters'
                        : 'Filters, $active active',
                    onPress: openAll,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _pad(_searchField(controller, hint: 'Search ExampleA')),
            // B: pill centred in a 44 hit row; 4 above keeps the visual gaps
            // near the 8/24 ladder (8 gave 15 above / 27 below)
            SizedBox(height: isB ? 4 : 8),
            // D: Filters entry + one removable chip per set filter
            if (layout == _FilterLayout.menu)
              _MenuStrip(
                defs: defs,
                selection: selection.value,
                onOpen: (key) => openMenu(focus: key),
                onRemove: (key) =>
                    selection.value = {...selection.value, key: const {}},
              )
            else
              // chips scroll; A/C: divider + Filters pinned on the right
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      // B: scroller kept inside the gutter (not from x 0,
                      // where it met the back-edge swipe)
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: isB ? _gutter : 0,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsetsDirectional.only(
                          start: isB ? 0 : _gutter,
                          end: isB ? 0 : 8,
                        ),
                        child: Row(
                          children: [
                            for (final (i, d) in chipOrder.indexed) ...[
                              if (i > 0) SizedBox(width: isB ? 12 : 8),
                              (layout == _FilterLayout.rowLarge
                                  ? _FilterChip.new
                                  : _CompactFilterChip.new)(
                                label: (isB ? _chipValueLabel : _chipLabel)(
                                  d,
                                  selection.value[d.key] ?? const {},
                                ),
                                active: isSet(d),
                                onPress: () => openOne(d),
                              ),
                            ],
                            if (!isB) const SizedBox(width: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!isB) ...[
                    Container(width: 1, height: 24, color: c.border),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: _gutter),
                      // count as text: a badge made the button taller (reflow)
                      child: MediaQuery.sizeOf(context).width < 360
                          ? FButton.icon(
                              variant: .outline,
                              semanticsLabel: active == 0
                                  ? 'Filters'
                                  : 'Filters, $active active',
                              onPress: openAll,
                              child: const Icon(FLucideIcons.slidersHorizontal),
                            )
                          : FButton(
                              variant: .outline,
                              mainAxisSize: .min,
                              prefix: const Icon(
                                FLucideIcons.slidersHorizontal,
                              ),
                              onPress: openAll,
                              child: Text(
                                active == 0 ? 'Filters' : 'Filters · $active',
                              ),
                            ),
                    ),
                  ],
                ],
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  _gutter,
                  isB ? 4 : 16,
                  _gutter,
                  32,
                ),
                children: [
                  if (isB)
                    // the active count stays visible (header icon has none)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              active == 0
                                  ? '${hits.length} results'
                                  : '${hits.length} results · $active ${active == 1 ? 'filter' : 'filters'}',
                              style: t.typography.body.xs.copyWith(
                                color: c.mutedForeground,
                              ),
                            ),
                          ),
                          if (active > 0)
                            FButton(
                              variant: .ghost,
                              mainAxisSize: .min,
                              onPress: () => selection.value = const {},
                              child: const Text('Clear filters'),
                            ),
                        ],
                      ),
                    )
                  else
                    Text(
                      '${hits.length} results',
                      style: t.typography.body.xs.copyWith(
                        color: c.mutedForeground,
                      ),
                    ),
                  const SizedBox(height: 8),
                  _grid([for (final h in hits) _Poster(h)]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact chip: forui has no chip and FButton xs is a 32 hit box, so a
/// 44-tall FTappable (hit area) carries an FBadge (32 visual), the Material
/// chip split (32 dp visual / 48 dp target).
class _CompactFilterChip extends StatelessWidget {
  const _CompactFilterChip({
    required this.label,
    required this.active,
    required this.onPress,
  });
  final String label;
  final bool active;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors;
    return FTappable(
      semanticsLabel: label,
      onPress: onPress,
      child: SizedBox(
        height: 44,
        child: Center(
          child: FBadge(
            variant: active ? .secondary : .outline,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                const SizedBox(width: 4),
                Icon(
                  FLucideIcons.chevronDown,
                  size: 14,
                  color: active ? c.secondaryForeground : c.foreground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter chip = opens a picker (chevron), not a toggle. Set = secondary.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onPress,
  });
  final String label;
  final bool active;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => FButton(
    variant: active ? .secondary : .outline,
    mainAxisSize: .min,
    suffix: const Icon(FLucideIcons.chevronDown),
    onPress: onPress,
    child: Text(label),
  );
}

// -- pickers ------------------------------------------------------------------

(int, int) _parseRange(_FilterDef def, Set<String> value) {
  if (value.isEmpty) return (def.dMin, def.dMax);
  final parts = value.first.split('–');
  return (int.parse(parts[0]), int.parse(parts[1]));
}

/// Picker body by [_FilterDef.mode]. [onPick] set = a single-select tap
/// commits at once (long lists: no Apply step).
class _FilterPicker extends StatelessWidget {
  const _FilterPicker({
    required this.def,
    required this.value,
    required this.onChanged,
    this.onPick,
    this.controller,
    this.query = '',
    this.pinned = const {},
    this.onValidity,
    this.forceWrap = false,
    this.autofocus = true,
  });

  /// menu: small option sets as toggles too (one control kind, compact)
  final bool forceWrap;

  /// text field focus on open (off inside the multi-filter menu)
  final bool autofocus;

  /// range only: false while the typed From/To is not a valid selection
  final ValueChanged<bool>? onValidity;
  final _FilterDef def;
  final Set<String> value;
  final ValueChanged<Set<String>> onChanged;
  final ValueChanged<Set<String>>? onPick;
  final TextEditingController? controller;
  final String query;

  /// selected when the picker opened: listed first, never re-sorted after
  final Set<String> pinned;

  Set<String> _toggle(String o) {
    if (def.kind == _FilterKind.single) return value.contains(o) ? {} : {o};
    if (value.contains(o)) return {...value}..remove(o);
    if (def.maxPick > 0 && value.length >= def.maxPick) return value;
    return {...value, o};
  }

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final mode = forceWrap && def.mode == _PickerMode.list && def.shortLabels
        ? _PickerMode.wrap
        : def.mode;
    switch (mode) {
      case _PickerMode.text:
        return FTextField(
          control: FTextFieldControl.managed(controller: controller),
          hint: 'Any ${def.title.toLowerCase()}',
          autofocus: autofocus,
          clearable: (v) => v.text.isNotEmpty,
        );
      case _PickerMode.range:
        return _RangePicker(
          def: def,
          value: value,
          onChanged: onChanged,
          onValidity: onValidity,
        );
      case _PickerMode.wrap:
        // many short options: toggles in a wrap fit without scrolling
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in def.options)
              FButton(
                variant: value.contains(o) ? .secondary : .outline,
                mainAxisSize: .min,
                prefix: value.contains(o)
                    ? const Icon(FLucideIcons.check)
                    : null,
                onPress: () => onChanged(_toggle(o)),
                child: Text(o),
              ),
          ],
        );
      case _PickerMode.list:
        return FSelectTileGroup<String>(
          control: FMultiValueControl.lifted(
            value: value,
            onChange: (next) {
              final v = def.kind == _FilterKind.single
                  ? next.difference(value).take(1).toSet()
                  : next;
              onChanged(v);
            },
          ),
          children: [
            for (final o in def.options)
              FSelectTile<String>(title: Text(o), value: o),
          ],
        );
      case _PickerMode.search:
        // pinned first (as opened), then the rest filtered by the query;
        // ticking never moves a row (no reflow under the finger)
        final q = query.trim().toLowerCase();
        bool match(String o) => q.isEmpty || o.toLowerCase().contains(q);
        final rows = [
          for (final o in def.options)
            if (pinned.contains(o) && match(o)) o,
          for (final o in def.options)
            if (!pinned.contains(o) && match(o)) o,
        ];
        if (rows.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No ${def.plural} match “$query”',
              textAlign: TextAlign.center,
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) => FSelectTileGroup<String>.builder(
            maxHeight: constraints.maxHeight,
            count: rows.length,
            control: FMultiValueControl.lifted(
              value: value,
              onChange: (next) {
                if (def.kind == _FilterKind.single) {
                  final picked = next.difference(value).take(1).toSet();
                  (onPick ?? onChanged)(picked.isEmpty ? value : picked);
                } else {
                  onChanged(next);
                }
              },
            ),
            tileBuilder: (context, i) => i < rows.length
                ? FSelectTile<String>(title: Text(rows[i]), value: rows[i])
                : null,
          ),
        );
    }
  }
}

/// Numeric range: From/To integer fields + a range slider, both bound to
/// the extension's int32 bounds. Invalid input (not a whole number, out of
/// bounds, From > To) is shown under the fields and never emitted; the
/// sheet disables Apply until it is valid.
class _RangePicker extends HookWidget {
  const _RangePicker({
    required this.def,
    required this.value,
    required this.onChanged,
    this.onValidity,
  });
  final _FilterDef def;
  final Set<String> value;
  final ValueChanged<Set<String>> onChanged;
  final ValueChanged<bool>? onValidity;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final (lo, hi) = _parseRange(def, value);
    final fromC = useTextEditingController(text: '$lo');
    final toC = useTextEditingController(text: '$hi');
    final error = useState<String?>(null);
    final span = def.rangeMax - def.rangeMin;
    // years stay linear; long count ranges (episodes 1-500) get sqrt so
    // typical values are not crushed into the first 3 % of the track
    final sqrtScale = span > 100;
    double toT(int v) {
      final x = span == 0 ? 0.0 : (v - def.rangeMin) / span;
      return sqrtScale ? math.sqrt(x) : x;
    }

    int fromT(double x) =>
        def.rangeMin + ((sqrtScale ? x * x : x) * span).round();

    void emit(int a, int b) =>
        onChanged(a == def.dMin && b == def.dMax ? {} : {'$a–$b'});

    // slider / Reset changed the value: refresh the fields
    useEffect(() {
      if (int.tryParse(fromC.text.trim()) != lo) fromC.text = '$lo';
      if (int.tryParse(toC.text.trim()) != hi) toC.text = '$hi';
      return null;
    }, [lo, hi]);

    void validate() {
      final a = int.tryParse(fromC.text.trim());
      final b = int.tryParse(toC.text.trim());
      final String? e;
      if (a == null || b == null) {
        e = 'Whole numbers only';
      } else if (a < def.rangeMin || b > def.rangeMax) {
        e = 'Between ${def.rangeMin} and ${def.rangeMax}';
      } else if (a > b) {
        e = 'From must not be greater than To';
      } else {
        e = null;
      }
      error.value = e;
      onValidity?.call(e == null);
      if (e == null) emit(a!, b!);
    }

    final digits = FilteringTextInputFormatter.allow(
      RegExp(def.rangeMin < 0 ? r'^-?\d*' : r'\d*'),
    );
    Widget field(String label, TextEditingController c) => FTextField(
      control: FTextFieldControl.managed(
        controller: c,
        onChange: (_) => validate(),
      ),
      label: Text(label),
      keyboardType: TextInputType.numberWithOptions(signed: def.rangeMin < 0),
      inputFormatters: [digits],
      textInputAction: TextInputAction.done,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: field('From', fromC)),
            const SizedBox(width: 8),
            Expanded(child: field('To', toC)),
          ],
        ),
        if (error.value != null) ...[
          const SizedBox(height: 8),
          Text(
            error.value!,
            style: t.typography.body.xs.copyWith(color: t.colors.destructive),
          ),
        ],
        const SizedBox(height: 16),
        // min == max: nothing to slide, the fields say it all
        if (span > 0)
          FSlider(
            control: FSliderControl.liftedContinuousRange(
              value: FSliderValue(min: toT(lo), max: toT(hi)),
              stepPercentage: span == 0 ? 1 : math.min(1, 1 / span),
              onChange: (v) {
                error.value = null;
                onValidity?.call(true);
                emit(fromT(v.min), fromT(v.max));
              },
            ),
          ),
        Text(
          value.isEmpty
              ? 'Default: ${def.dMin} – ${def.dMax}${def.unit.isEmpty ? '' : ' ${def.unit}'}'
              : '$lo – $hi${def.unit.isEmpty ? '' : ' ${def.unit}'}',
          style: t.typography.body.xs.copyWith(color: t.colors.mutedForeground),
        ),
      ],
    );
  }
}

/// Search field + count line above a search picker.
class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.def,
    required this.selected,
    required this.controller,
  });
  final _FilterDef def;
  final int selected;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FTextField(
          control: FTextFieldControl.managed(controller: controller),
          hint: 'Search ${def.options.length} ${def.plural}',
          clearable: (v) => v.text.isNotEmpty,
          prefixBuilder: (context, style, variants) => Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Icon(
              FLucideIcons.search,
              size: 18,
              color: t.colors.mutedForeground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          selected == 0
              ? '${def.options.length} ${def.plural}'
              : '$selected selected · ${def.options.length} ${def.plural}',
          style: t.typography.body.xs.copyWith(color: t.colors.mutedForeground),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Apply label names the result: "Apply 3 genres", "Apply", "Clear Genre".
String _applyLabel(_FilterDef def, Set<String> draft, Set<String> before) {
  if (draft.isEmpty && before.isNotEmpty) return 'Clear ${def.title}';
  if (def.kind == _FilterKind.multi && draft.length > 1) {
    return 'Apply ${draft.length} ${def.plural}';
  }
  return 'Apply';
}

Widget _sheetFrame(
  BuildContext context, {
  required String title,
  Widget? leading,
  Widget? headerAction,
  required Widget body,
  Widget? footer,
  bool fill = false,
}) {
  final t = context.theme;
  final c = t.colors;
  return DecoratedBox(
    decoration: BoxDecoration(
      color: c.background,
      border: Border(top: BorderSide(color: c.border)),
      borderRadius: BorderRadius.vertical(top: t.style.borderRadius.lg.topLeft),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          _gutter,
          8,
          _gutter,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // grabber: drag-to-dismiss hint only; Cancel is the real exit
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  if (leading != null) ...[leading, const SizedBox(width: 4)],
                  Expanded(
                    child: Text(
                      title,
                      style: t.typography.body.md.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ?headerAction,
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (fill) Expanded(child: body) else body,
            if (footer != null) ...[const SizedBox(height: 16), footer],
          ],
        ),
      ),
    ),
  );
}

Widget _footer(
  BuildContext context, {
  required String apply,
  required VoidCallback onApply,
  bool enabled = true,
}) => Row(
  children: [
    Expanded(
      child: FButton(
        variant: .outline,
        onPress: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
    ),
    const SizedBox(width: 8),
    Expanded(
      child: FButton(onPress: enabled ? onApply : null, child: Text(apply)),
    ),
  ],
);

/// Tall fixed sheet for search pickers / all filters: the list scrolls
/// inside, the sheet itself never changes height while typing.
double _tallSheet(BuildContext context) =>
    MediaQuery.sizeOf(context).height * 0.85;

/// One filter in a bottom sheet: staged draft, Apply commits, Cancel /
/// swipe / Back / scrim discard. Long single-select: a tap commits.
Future<Set<String>?> _showFilterSheet(
  BuildContext context,
  _FilterDef def,
  Set<String>? current, {
  String query = '',
}) => showFSheet<Set<String>>(
  context: context,
  side: .btt,
  mainAxisMaxRatio: def.mode == _PickerMode.search ? 0.9 : 0.8,
  builder: (context) =>
      _OneFilterSheet(def: def, initial: current ?? {}, query: query),
);

class _OneFilterSheet extends HookWidget {
  const _OneFilterSheet({
    required this.def,
    required this.initial,
    this.query = '',
  });
  final _FilterDef def;
  final Set<String> initial;
  final String query;

  @override
  Widget build(BuildContext context) {
    final draft = useState(initial);
    final valid = useState(true);
    final text = useTextEditingController(
      text: def.kind == _FilterKind.text && initial.isNotEmpty
          ? initial.first
          : '',
    );
    final search = useTextEditingController(text: query);
    final q = useValueListenable(search).text;
    final searching = def.mode == _PickerMode.search;
    final singleSearch = searching && def.kind == _FilterKind.single;
    Set<String> result() => def.kind == _FilterKind.text
        ? {if (text.text.trim().isNotEmpty) text.text.trim()}
        : draft.value;

    final frame = _sheetFrame(
      context,
      title: def.title,
      fill: searching,
      headerAction: draft.value.isEmpty && def.kind != _FilterKind.text
          ? null
          : FButton(
              variant: .ghost,
              mainAxisSize: .min,
              onPress: () {
                if (singleSearch) {
                  Navigator.of(context).pop(<String>{});
                  return;
                }
                draft.value = {};
                text.clear();
              },
              child: Text(singleSearch ? 'Clear' : 'Reset'),
            ),
      body: searching
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SearchHeader(
                  def: def,
                  selected: draft.value.length,
                  controller: search,
                ),
                Expanded(
                  child: _FilterPicker(
                    def: def,
                    value: draft.value,
                    query: q,
                    pinned: initial,
                    onChanged: (v) => draft.value = v,
                    onPick: (v) => Navigator.of(context).pop(v),
                  ),
                ),
              ],
            )
          : _FilterPicker(
              def: def,
              value: draft.value,
              controller: text,
              onChanged: (v) => draft.value = v,
              onValidity: (ok) => valid.value = ok,
            ),
      // single choice from a long list: the tap is the commit; Cancel
      // stays visible (every overlay needs an explicit way out)
      footer: singleSearch
          ? SizedBox(
              width: double.infinity,
              child: FButton(
                variant: .outline,
                onPress: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            )
          : _footer(
              context,
              apply: _applyLabel(def, result(), initial),
              onApply: () => Navigator.of(context).pop(result()),
              enabled: valid.value,
            ),
    );
    return searching
        ? SizedBox(height: _tallSheet(context), child: frame)
        : frame;
  }
}

/// Comparison only: the same picker in a centred dialog.
Future<Set<String>?> _showFilterDialog(
  BuildContext context,
  _FilterDef def,
  Set<String>? current,
) => showFDialog<Set<String>>(
  context: context,
  builder: (context, style, animation) => HookBuilder(
    builder: (context) {
      final draft = useState(current ?? <String>{});
      return MiruDialog(
        style: style,
        animation: animation,
        direction: Axis.vertical,
        title: Text(def.title),
        body: _FilterPicker(
          def: def,
          value: draft.value,
          onChanged: (v) => draft.value = v,
        ),
        actions: [
          FButton(
            onPress: () => Navigator.of(context).pop(draft.value),
            child: Text(_applyLabel(def, draft.value, current ?? {})),
          ),
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      );
    },
  ),
);

/// Filters button: an index of every filter (title + current value) that
/// drills into one picker *inside the same sheet* (Back, never a second
/// sheet). Scales to 10+ filters with 100s of options each.
Future<Map<String, Set<String>>?> _showAllFiltersSheet(
  BuildContext context,
  List<_FilterDef> defs,
  Map<String, Set<String>> current, {
  String? drill,
}) => showFSheet<Map<String, Set<String>>>(
  context: context,
  side: .btt,
  mainAxisMaxRatio: 0.9,
  builder: (context) =>
      _AllFiltersSheet(defs: defs, initial: current, drill: drill),
);

class _AllFiltersSheet extends HookWidget {
  const _AllFiltersSheet({
    required this.defs,
    required this.initial,
    this.drill,
  });
  final List<_FilterDef> defs;
  final Map<String, Set<String>> initial;
  final String? drill;

  @override
  Widget build(BuildContext context) {
    final draft = useState(initial);
    final valid = useState(true);
    final openKey = useState<String?>(drill);
    final search = useTextEditingController();
    final q = useValueListenable(search).text;
    final text = useTextEditingController();
    final count = draft.value.values.where((v) => v.isNotEmpty).length;
    final apply = count == 0
        ? 'Show all results'
        : 'Apply $count ${count == 1 ? 'filter' : 'filters'}';
    void commit() => Navigator.of(context).pop(draft.value);
    void set(String key, Set<String> v) =>
        draft.value = {...draft.value, key: v};

    final Widget frame;
    final open = openKey.value == null
        ? null
        : defs.firstWhere((d) => d.key == openKey.value);
    if (open == null) {
      // index: one row per filter, current value as details
      frame = _sheetFrame(
        context,
        title: 'Filters',
        fill: true,
        headerAction: count == 0
            ? null
            : FButton(
                variant: .ghost,
                mainAxisSize: .min,
                onPress: () => draft.value = const {},
                child: const Text('Reset all'),
              ),
        body: SingleChildScrollView(
          child: FTileGroup(
            divider: .indented,
            children: [
              for (final d in defs)
                FTile(
                  title: Text(d.title),
                  details: Text(
                    (draft.value[d.key]?.isEmpty ?? true)
                        ? (d.kind == _FilterKind.range
                              ? 'Default ${d.dMin}–${d.dMax}'
                              : 'Any')
                        : _chipValueLabel(
                            d,
                            draft.value[d.key]!,
                          ).replaceFirst('${d.title}: ', ''),
                  ),
                  suffix: const Icon(FLucideIcons.chevronRight),
                  onPress: () {
                    search.clear();
                    text.text = d.kind == _FilterKind.text
                        ? (draft.value[d.key]?.firstOrNull ?? '')
                        : '';
                    openKey.value = d.key;
                  },
                ),
            ],
          ),
        ),
        footer: _footer(context, apply: apply, onApply: commit),
      );
    } else {
      // drilled: Back returns to the index; one primary commits everything
      final value = draft.value[open.key] ?? const <String>{};
      final searching = open.mode == _PickerMode.search;
      frame = _sheetFrame(
        context,
        title: open.title,
        fill: true,
        leading: FButton.icon(
          variant: .ghost,
          semanticsLabel: 'Back to all filters',
          onPress: () {
            if (open.kind == _FilterKind.text) {
              set(open.key, {
                if (text.text.trim().isNotEmpty) text.text.trim(),
              });
            }
            openKey.value = null;
          },
          child: const Icon(FLucideIcons.chevronLeft),
        ),
        headerAction: value.isEmpty
            ? null
            : FButton(
                variant: .ghost,
                mainAxisSize: .min,
                onPress: () {
                  set(open.key, {});
                  text.clear();
                },
                child: const Text('Reset'),
              ),
        body: searching
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SearchHeader(
                    def: open,
                    selected: value.length,
                    controller: search,
                  ),
                  Expanded(
                    child: _FilterPicker(
                      def: open,
                      value: value,
                      query: q,
                      pinned: initial[open.key] ?? const {},
                      onChanged: (v) => set(open.key, v),
                      // single from a long list: tap picks, back to index
                      onPick: (v) {
                        set(open.key, v);
                        openKey.value = null;
                      },
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                child: _FilterPicker(
                  def: open,
                  value: value,
                  controller: text,
                  onChanged: (v) => set(open.key, v),
                  onValidity: (ok) => valid.value = ok,
                ),
              ),
        footer: SizedBox(
          width: double.infinity,
          child: FButton(
            onPress: valid.value ? commit : null,
            child: Text(apply),
          ),
        ),
      );
    }
    return SizedBox(height: _tallSheet(context), child: frame);
  }
}

// -- D: flat filter menu + overview strip ---------------------------------------

/// Overview + entry (FILTER_RULES R2/R3): `Filters · N` first, then one chip
/// per set filter. Chip body opens the menu at that section; × removes it
/// (one tap). Nothing at all when the extension declares no filters.
class _MenuStrip extends StatelessWidget {
  const _MenuStrip({
    required this.defs,
    required this.selection,
    required this.onOpen,
    required this.onRemove,
  });

  final List<_FilterDef> defs;
  final Map<String, Set<String>> selection;
  final ValueChanged<String?> onOpen;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    if (defs.isEmpty) return const SizedBox(height: 8);
    final c = context.theme.colors;
    final set = [
      for (final d in defs)
        if (selection[d.key]?.isNotEmpty ?? false) d,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(_gutter, 4, _gutter, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FTappable(
              semanticsLabel: set.isEmpty
                  ? 'Filters'
                  : 'Filters, ${set.length} active',
              onPress: () => onOpen(null),
              child: SizedBox(
                height: 44,
                child: Center(
                  child: FBadge(
                    variant: .outline,
                    style: _chipBadgeStyle(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          FLucideIcons.slidersHorizontal,
                          size: 12,
                          color: c.foreground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          set.isEmpty ? 'Filters' : 'Filters · ${set.length}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            for (final d in set) ...[
              const SizedBox(width: 6),
              _RemovableChip(
                removeKey: ValueKey('remove-${d.key}'),
                label: _chipValueLabel(d, selection[d.key]!),
                onOpen: () => onOpen(d.key),
                onRemove: () => onRemove(d.key),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// favorites' SearchPill metrics on an FBadge: 12 px label, 11 px sides.
FBadgeStyleDelta _chipBadgeStyle(BuildContext context) => .delta(
  padding: .value(const EdgeInsets.symmetric(horizontal: 11, vertical: 7)),
  labelTextStyle: .delta(fontSize: context.theme.typography.body.xs2.fontSize),
);

/// One pill, two 44-tall hit areas: label (opens the menu at this filter)
/// and × (removes it). The pill is drawn behind both.
class _RemovableChip extends StatelessWidget {
  const _RemovableChip({
    required this.label,
    required this.onOpen,
    required this.onRemove,
    this.removeKey,
  });

  /// test hook for the × hit area
  final Key? removeKey;
  final String label;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final c = t.colors;
    final text = t.typography.body.xs2.copyWith(
      fontWeight: FontWeight.w500,
      color: c.secondaryForeground,
    );
    return SizedBox(
      height: 44,
      child: Stack(
        children: [
          Positioned.fill(
            top: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: c.secondary,
                shape: RoundedSuperellipseBorder(
                  borderRadius: t.style.borderRadius.pill,
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FTappable(
                semanticsLabel: 'Edit $label',
                onPress: onOpen,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: SizedBox(
                    height: 44,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 11),
                      child: Align(
                        widthFactor: 1,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              FTappable(
                key: removeKey,
                semanticsLabel: 'Remove $label',
                onPress: onRemove,
                child: SizedBox(
                  width: 32,
                  height: 44,
                  child: Icon(
                    FLucideIcons.x,
                    size: 12,
                    color: c.secondaryForeground,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The filter menu (FILTER_RULES R1/R4/R5/R6): every filter inline as a
/// section of one tall sheet, one Apply. ≤ 30 options -> toggles; > 30 ->
/// forui searchable field; range / text inline. Opened with [focus] it
/// scrolls to that section.
Future<Map<String, Set<String>>?> _showFilterMenu(
  BuildContext context,
  List<_FilterDef> defs,
  Map<String, Set<String>> current, {
  String? focus,
}) => showFSheet<Map<String, Set<String>>>(
  context: context,
  side: .btt,
  mainAxisMaxRatio: 0.9,
  builder: (context) =>
      _FilterMenuSheet(defs: defs, initial: current, focus: focus),
);

class _FilterMenuSheet extends HookWidget {
  const _FilterMenuSheet({
    required this.defs,
    required this.initial,
    this.focus,
  });

  final List<_FilterDef> defs;
  final Map<String, Set<String>> initial;
  final String? focus;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final draft = useState(initial);
    // per range: valid? (Apply waits for all)
    final invalid = useState(<String>{});
    final keys = useMemoized(() => {for (final d in defs) d.key: GlobalKey()});
    // bumped by Clear / Reset: re-creates that picker (drops a range's
    // stale error text and typed fields)
    final resets = useState(<String, int>{});
    final texts = useMemoized(
      () => {
        for (final d in defs)
          if (d.kind == _FilterKind.text)
            d.key: TextEditingController(
              text: initial[d.key]?.firstOrNull ?? '',
            ),
      },
    );
    // typing in a text filter shows / hides its Clear
    useListenable(useMemoized(() => Listenable.merge(texts.values.toList())));
    useEffect(() {
      if (focus == null) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = keys[focus]?.currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(ctx, alignment: 0);
        }
      });
      return null;
    }, const []);

    void set(String key, Set<String> v) =>
        draft.value = {...draft.value, key: v};
    Set<String> valueOf(_FilterDef d) => d.kind == _FilterKind.text
        ? {
            if ((texts[d.key]?.text.trim() ?? '').isNotEmpty)
              texts[d.key]!.text.trim(),
          }
        : (draft.value[d.key] ?? const {});
    final belowMin = [
      for (final d in defs)
        if (d.minPick > 0 && valueOf(d).length < d.minPick) d,
    ];
    final active = defs.where((d) => valueOf(d).isNotEmpty).length;
    final apply = active == 0
        ? 'Show all results'
        : 'Apply $active ${active == 1 ? 'filter' : 'filters'}';

    String? hint(_FilterDef d) {
      final n = valueOf(d).length;
      if (d.minPick > 0 && n < d.minPick) return 'Pick at least ${d.minPick}';
      if (d.maxPick > 0) return 'Up to ${d.maxPick} · $n picked';
      return null;
    }

    Widget section(_FilterDef d) {
      final h = hint(d);
      final control = switch (d.mode) {
        _PickerMode.search => _InlineSearchSelect(
          key: ValueKey('search-${d.key}'),
          def: d,
          value: draft.value[d.key] ?? const {},
          onChanged: (v) => set(d.key, v),
        ),
        _ => _FilterPicker(
          def: d,
          value: draft.value[d.key] ?? const {},
          controller: texts[d.key],
          forceWrap: true,
          autofocus: false,
          onChanged: (v) => set(d.key, v),
          onValidity: (ok) => invalid.value = ok
              ? ({...invalid.value}..remove(d.key))
              : {...invalid.value, d.key},
        ),
      };
      return Padding(
        key: keys[d.key],
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 44 tall so Clear / Reset gets a full hit box; the row's own
            // slack replaces the 8 gap under the title
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      d.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.tileGroupStyle.labelTextStyle.base,
                    ),
                  ),
                  if (h != null)
                    Text(
                      h,
                      style: t.typography.body.xs.copyWith(
                        color: d.minPick > 0 && valueOf(d).length < d.minPick
                            ? t.colors.destructive
                            : t.colors.mutedForeground,
                      ),
                    ),
                  // muted per-section action, only when this filter is set
                  if (valueOf(d).isNotEmpty)
                    FTappable(
                      semanticsLabel:
                          '${d.kind == _FilterKind.range ? 'Reset' : 'Clear'} ${d.title}',
                      onPress: () {
                        texts[d.key]?.clear();
                        set(d.key, const {});
                        invalid.value = {...invalid.value}..remove(d.key);
                        resets.value = {
                          ...resets.value,
                          d.key: (resets.value[d.key] ?? 0) + 1,
                        };
                      },
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 12),
                          child: Align(
                            widthFactor: 1,
                            child: Text(
                              d.kind == _FilterKind.range ? 'Reset' : 'Clear',
                              style: t.typography.body.xs.copyWith(
                                color: t.colors.mutedForeground,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            KeyedSubtree(
              key: ValueKey('${d.key}-${resets.value[d.key] ?? 0}'),
              child: control,
            ),
          ],
        ),
      );
    }

    final frame = _sheetFrame(
      context,
      title: 'Filters',
      fill: true,
      headerAction: active == 0
          ? null
          : FButton(
              variant: .ghost,
              mainAxisSize: .min,
              onPress: () {
                draft.value = const {};
                for (final c in texts.values) {
                  c.clear();
                }
                invalid.value = {};
                resets.value = {
                  for (final d in defs) d.key: (resets.value[d.key] ?? 0) + 1,
                };
              },
              child: const Text('Reset all'),
            ),
      body: defs.isEmpty
          ? Center(
              child: Text(
                'This source has no filters',
                style: t.typography.body.xs.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            )
          : ListView(children: [for (final d in defs) section(d)]),
      footer: _footer(
        context,
        apply: apply,
        enabled: invalid.value.isEmpty && belowMin.isEmpty,
        onApply: () =>
            Navigator.of(context)
                .pop({for (final d in defs) d.key: valueOf(d)}),
      ),
    );
    return SizedBox(height: _tallSheet(context), child: frame);
  }
}

/// > 30 options inside the menu: forui's searchable select field (popover
/// list with a search box); the field shows the current value / tags.
class _InlineSearchSelect extends StatelessWidget {
  const _InlineSearchSelect({
    super.key,
    required this.def,
    required this.value,
    required this.onChanged,
  });

  final _FilterDef def;
  final Set<String> value;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    Iterable<String> filter(String q) {
      final needle = q.trim().toLowerCase();
      return needle.isEmpty
          ? def.options
          : def.options.where((o) => o.toLowerCase().contains(needle));
    }

    final items = {for (final o in def.options) o: o};
    if (def.kind == _FilterKind.single) {
      return FSelect<String>.search(
        items: items,
        filter: filter,
        hint: 'Any ${def.title.toLowerCase()}',
        control: FSelectControl.lifted(
          value: value.firstOrNull,
          onChange: (v) => onChanged(v == null ? {} : {v}),
        ),
        clearable: true,
      );
    }
    return FMultiSelect<String>.search(
      items,
      filter: filter,
      hint: Text('Any ${def.title.toLowerCase()}'),
      clearable: true,
      control: FMultiValueControl.lifted(
        value: value,
        onChange: (next) {
          if (def.maxPick > 0 && next.length > def.maxPick) return;
          onChanged(next);
        },
      ),
    );
  }
}
