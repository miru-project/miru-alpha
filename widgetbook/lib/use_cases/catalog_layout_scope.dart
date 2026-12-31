import 'package:flutter/services.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../story_switcher.dart' show storyFile;
import 'breakpoint_scope.dart';

/// The catalog-wide LAYOUT SWITCH — the app's Ctrl+Shift+D, mirrored.
///
/// The real debug app boots as the phone frame and swaps to the full desktop
/// passthrough on Ctrl+Shift+D (app_bootstrap.dart). The catalog grew its own
/// two frames ([PhoneFrame], the desktop [DesktopAppFrame] in app_pages) with
/// no shared toggle: a story rendered mobile OR desktop depending on which
/// wrapper the use-case picked, and there was no way to flip one story's
/// breakpoint without editing code.
///
/// This notifier is the single toggle. The catalog app wraps every story in
/// a [CatalogLayoutScope] that listens for the SAME key combo and flips the
/// state, and the frames read the state to decide their geometry — so one
/// key press moves a story between mobile and desktop exactly like the app.
///
/// Default is MOBILE (412x916), matching the app's own boot shape.
final catalogLayoutProvider =
    NotifierProvider<CatalogLayoutNotifier, CatalogBreakpoint>(
      CatalogLayoutNotifier.new,
    );

/// The current catalog-wide breakpoint; [CatalogLayoutNotifier.toggle] flips
/// it. Global (not autoDispose): the choice should survive story switches —
/// flipping to desktop and selecting another story keeps desktop.
class CatalogLayoutNotifier extends Notifier<CatalogBreakpoint> {
  void toggle() => _set(
    state == CatalogBreakpoint.desktop
        ? CatalogBreakpoint.mobile
        : CatalogBreakpoint.desktop,
  );

  /// Ctrl+Shift+T: tablet on its side, upright, back to the phone.
  void nextTablet() => _set(switch (state) {
    CatalogBreakpoint.tablet => CatalogBreakpoint.tabletPortrait,
    CatalogBreakpoint.tabletPortrait => CatalogBreakpoint.mobile,
    _ => CatalogBreakpoint.tablet,
  });

  void _set(CatalogBreakpoint next) {
    state = next;
    _writeLayoutFile();
  }

  /// Takes a mode written from outside (`wb_headless.py shot --layout`).
  void sync() {
    final next = _readLayoutFile();
    if (next != state) state = next;
  }

  @override
  CatalogBreakpoint build() {
    // Restore the last mode so a relaunch keeps the layout the reviewer was
    // in, and write the initial value for the capture tool.
    final restored = _readLayoutFile();
    Future.microtask(_writeLayoutFile);
    return restored;
  }

  void _writeLayoutFile() {
    try {
      File(layoutFile).writeAsStringSync(state.name);
    } catch (_) {
      // Best-effort: the file only feeds the capture helper.
    }
  }

  CatalogBreakpoint _readLayoutFile() {
    try {
      final raw = File(layoutFile).readAsStringSync().trim();
      return CatalogBreakpoint.values.asNameMap()[raw] ??
          CatalogBreakpoint.mobile;
    } catch (_) {
      return CatalogBreakpoint.mobile;
    }
  }
}

/// Marks the story-file line as "render WITHOUT the widgetbook scaffold"
/// (Ctrl+Shift+W): read by main.dart when composing the initial route.
const String chromeOffMarker = 'chrome-off:';

/// The current catalog layout, mirrored to a file for the capture helper
/// (`scripts/wb.dart screenshot`), which has no VM-service connection and
/// must know whether to crop to the 412 phone column or keep the full canvas.
const String layoutFile = '/tmp/miru_wb_layout';

/// Observes the app's own key combo (Ctrl+Shift+D) and flips the layout.
///
/// The handler only OBSERVES the combo (returns false), so it never consumes
/// events a real keyboard owner needs — the same contract the app shell
/// uses. Ctrl+Shift+D is the only binding: the catalog has no portrait /
/// landscape need (the phone frame is fixed 412x916).
class CatalogLayoutScope extends ConsumerStatefulWidget {
  const CatalogLayoutScope({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CatalogLayoutScope> createState() => _CatalogLayoutScopeState();
}

class _CatalogLayoutScopeState extends ConsumerState<CatalogLayoutScope> {
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final combo =
        HardwareKeyboard.instance.isControlPressed &&
        HardwareKeyboard.instance.isShiftPressed;
    if (combo && event.logicalKey == LogicalKeyboardKey.keyD) {
      ref.read(catalogLayoutProvider.notifier).toggle();
    }
    if (combo && event.logicalKey == LogicalKeyboardKey.keyT) {
      ref.read(catalogLayoutProvider.notifier).nextTablet();
    }
    // Ctrl+Shift+W: the catalog's own chrome toggle — the same bypass idea
    // as the app's Ctrl+Shift+D, applied to the WIDGETBOOK SCAFFOLD. The
    // navigation sidebar and the addons/knobs panels shrink the story canvas
    // to a strip of the window; with them off the story renders full-window.
    //
    // It is implemented through the STORY FILE, not a direct state.panels
    // write: the panels field is route-driven — notifyListeners syncs the
    // current URI and updateFromRouteConfig resets panels FROM the uri, so a
    // field write is clobbered on the very next route tick. The story
    // switcher re-keys the whole catalog when the file changes, and the new
    // catalog builds its initial route with `panels=` baked in — the same
    // mechanism preview mode already uses.
    if (combo && event.logicalKey == LogicalKeyboardKey.keyW) {
      final raw = File(storyFile).readAsStringSync().trim();
      final chromeOff = raw.startsWith(chromeOffMarker);
      final bare = chromeOff
          ? raw.substring(chromeOffMarker.length).trim()
          : raw;
      File(storyFile)
          .writeAsStringSync(chromeOff ? bare : '$chromeOffMarker$bare');
    }
    return false;
  }

  Timer? _poll;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _poll = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) => ref.read(catalogLayoutProvider.notifier).sync(),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The small status line the app shell prints its own mode with — mirrored
/// so the current catalog breakpoint is always VISIBLE, not hidden in state:
/// "CATALOG MOBILE 412x916 (Ctrl+Shift+D: desktop)". Draped over the story
/// canvas' top-left corner so a screenshot of any story carries the mode.
class CatalogLayoutBadge extends ConsumerWidget {
  const CatalogLayoutBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breakpoint = ref.watch(catalogLayoutProvider);
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(switch (breakpoint) {
            CatalogBreakpoint.desktop =>
              'CATALOG DESKTOP (Ctrl+Shift+D: mobile)',
            CatalogBreakpoint.mobile =>
              'CATALOG MOBILE 412x916 (Ctrl+Shift+D: desktop, T: tablet)',
            CatalogBreakpoint.tablet || CatalogBreakpoint.tabletPortrait =>
              'CATALOG TABLET (Ctrl+Shift+T: next)',
          }, style: const TextStyle(color: Color(0x62FFFFFF), fontSize: 10)),
        ),
      ),
    );
  }
}

/// The canvas size the CURRENT catalog breakpoint calls for.
///
/// Mobile keeps the phone's 412x916; desktop takes the whole viewport (the
/// story canvas), the way the app's desktop passthrough renders full-bleed.
const mobileCanvasSize = Size(412, 916);
const tabletCanvasSize = Size(1280, 800);

Size desktopCanvasSize(BuildContext context) =>
    Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height);

/// The platform variant the CURRENT breakpoint calls for — the single read
/// every frame should use, so the theme twin and the control sizing can
/// never disagree (the shrunken-desktop bug this closes).
FPlatformVariant platformVariantFor(CatalogBreakpoint breakpoint) =>
    breakpoint == CatalogBreakpoint.desktop
    ? desktopPlatformVariant
    : touchPlatformVariant;
