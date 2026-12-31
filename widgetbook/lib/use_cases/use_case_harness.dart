import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/scaffold/pane_media.dart';
import 'package:miru_alpha/ui/features/main_page/shell_nav.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

import 'breakpoint_scope.dart';
import 'catalog_layout_scope.dart';

/// Frame every catalog use-case renders inside.
///
/// Mirrors the app's own shell pieces a use-case may exercise: FToaster hosts
/// showFToast (mirrors app_bootstrap's builder wrap), the padding keeps dense
/// components off the viewport edge, and centering frames leaf components the
/// way the AlignmentAddon would without double-wrapping full-screen layouts.
/// The FTheme comes from the catalog's ThemeAddon, not from here — use-cases
/// always render the theme currently selected in the catalog UI.
Widget catalogFrame(Widget child, {bool center = true, bool padded = true}) {
  Widget result = child;
  if (padded) {
    result = Padding(padding: const EdgeInsets.all(16), child: result);
  }
  if (center) result = Center(child: result);
  return FToaster(child: result);
}

/// A phone-sized canvas that *is* a phone as far as Flutter and forui are
/// concerned.
///
/// Sizing the box is not enough, and that is the trap this frame exists to
/// close: forui reads touch typography and control sizes from the
/// [FThemeData] (`touch: true`), and anything responsive reads [MediaQuery] —
/// `FDialog.adaptive` picks its vertical layout below `breakpoints.sm` (640),
/// and the app's own width checks do the same. A 412-wide box inside the
/// catalog's 1900-wide window therefore rendered *desktop* tokens and took
/// *desktop* branches: a story labelled mobile was a desktop story in a small
/// box.
///
/// So the frame supplies all three things a phone has:
///
/// * a phone-sized [MediaQuery], so width-driven code sees 412, not the window;
/// * the touch twin of the ambient theme, paired by brightness exactly the way
///   `ThemeUtils.getThemeData` pairs them in the app at startup;
/// * its own [Navigator], so a dialog opened from a mobile story covers the
///   phone's screen instead of floating over the whole catalog.
///
/// A catalog theme with no touch twin in [MiruThemes] would silently fall back
/// to desktop tokens here — add the pair to `MiruThemes` when adding a theme.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({
    super.key,
    required this.child,
    // The real Galaxy Note 20 logical size (412x916), the same device
    // widgetbook's own ViewportAddon offers — not an invented 412x915.
    this.width = 412,
    this.height = 916,
    this.forceDark = false,
    this.rail = true,
  });

  final Widget child;
  final double width;
  final double height;

  /// Tablet modes: the page sits beside the nav rail, as in the app's shell.
  /// Off for full-screen routes (watch, readers).
  final bool rail;

  /// Pins the dark zinc surface regardless of the catalog's ambient theme.
  ///
  /// The catalog's ThemeAddon starts on LIGHT, and the frame picks its touch
  /// twin by the ambient brightness -- so a story that must show the app's
  /// dark surface (the downloads screens and the favorite page both live on
  /// it) would otherwise render a light phone screen in the catalog.
  final bool forceDark;

  /// The platform theme a frame paints for [context]'s ambient theme.
  ///
  /// Stories that report a theme to the app controller must use the SAME
  /// resolution the frame uses, or the page renders with tokens the frame
  /// never applies: resolving against the catalog window (1280px) picks the
  /// DESKTOP twin for a 412px phone.
  static MiruPlatformTheme platformTheme(
    BuildContext context, {
    bool forceDark = false,
  }) => (forceDark || context.theme.colors.brightness == Brightness.dark)
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;

  @override
  Widget build(BuildContext context) {
    // THE READ MUST BE A Consumer, NOT containerOf(this.context).
    //
    // Most stories wrap themselves in their OWN ProviderScope
    // (UncontrolledProviderScope / a plain ProviderContainer) to stub data
    // providers. containerOf resolves the NEAREST scope — the story's own
    // container, which has no parent link to the catalog's root — so the
    // layout provider is not visible from here: the read threw (or worse,
    // listened to the wrong container that never changes), and Ctrl+Shift+D
    // did nothing. A ConsumerWidget reads through its OWN element position
    // at the catalog ROOT scope (above the story's inner scope), where the
    // layout provider lives, and rebuilds the frame on every toggle.
    return Consumer(
      builder: (context, ref, _) {
        final breakpoint = ref.watch(catalogLayoutProvider);
        return _FrameBody(
          key: ValueKey(breakpoint),
          breakpoint: breakpoint,
          width: width,
          height: height,
          forceDark: forceDark,
          rail: rail,
          child: child,
        );
      },
    );
  }
}

/// The frame's body, split out so the breakpoint read is a Consumer rebuild
/// rather than a containerOf from inside a story-owned provider scope.
class _FrameBody extends StatelessWidget {
  const _FrameBody({
    super.key,
    required this.breakpoint,
    required this.width,
    required this.height,
    required this.forceDark,
    required this.rail,
    required this.child,
  });

  final CatalogBreakpoint breakpoint;
  final double width;
  final double height;
  final bool forceDark;
  final bool rail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDesktop = breakpoint == CatalogBreakpoint.desktop;
    final isTablet =
        breakpoint == CatalogBreakpoint.tablet ||
        breakpoint == CatalogBreakpoint.tabletPortrait;
    final canvas = switch (breakpoint) {
      CatalogBreakpoint.desktop => desktopCanvasSize(context),
      CatalogBreakpoint.mobile => Size(width, height),
      CatalogBreakpoint.tablet => tabletCanvasSize,
      CatalogBreakpoint.tabletPortrait => tabletCanvasSize.flipped,
    };
    final platform = PhoneFrame.platformTheme(context, forceDark: forceDark);
    final theme = isDesktop ? platform.desktop : platform.touch;
    // Screens built on MiruScaffold re-wrap themselves in the app
    // controller's FThemeData, which resolves touch vs desktop from the REAL
    // window (1600px here) unless a preview width is set -- so every phone
    // story rendered DESKTOP tokens (10px xs2 meta, 24px xs buttons) inside
    // the phone frame. Point the resolver at the frame's width, the same
    // hook the app's own debug mobile preview uses.
    ThemeUtils.mobilePreviewWidth = isDesktop ? null : canvas.width;

    // A phone story that mounts a screen reading Riverpod (the app's
    // MiruScaffold reads applicationControllerProvider) needs a scope of its
    // own -- the catalog's MaterialApp does not provide one. Without it the
    // story dies with "Bad state: No ProviderScope found" and the preview
    // paints Flutter's red error screen.
    //
    // But a story that already brings its OWN scope (the favorite story
    // wraps the frame in an UncontrolledProviderScope so it can override
    // the favorite page provider) must not get a second one: Riverpod
    // asserts "ProviderScope was rebuilt with a different ProviderScope
    // ancestor" and the story paints the red error screen instead.
    // containerOf THROWS when there is no ancestor scope, so the check is a
    // try/catch rather than a null comparison.
    bool hasAncestorScope() {
      try {
        ProviderScope.containerOf(context, listen: false);
        return true;
      } on Object {
        return false;
      }
    }

    final hasScope = hasAncestorScope();

    Widget scoped(Widget child) =>
        hasScope ? child : ProviderScope(child: child);

    // Desktop stories take the whole canvas; mobile stories stay centered
    // at the phone size. The ColoredBox + MediaQuery keep the same shape the
    // original frame had — only the numbers follow the breakpoint.
    final frame = FTheme(
      data: theme,
      // The catalog runs on Linux, and forui resolves CONTROL SIZING
      // against the platform variant -- not against FThemeData.touch,
      // which only picks the inherited style. With the platform left at
      // the host's, every control rendered at its DESKTOP size (a `sm`
      // button at 32px instead of 40px, a `md` field at 36 instead of
      // 44), so the whole page read as a shrunken desktop layout inside
      // the phone frame. The variant follows the catalog breakpoint so
      // the flip re-sizes controls as well as the canvas.
      platform: platformVariantFor(breakpoint),
      child: scoped(
        Localizations(
          // ReorderableListView (the downloads queue's drag handle) needs
          // MaterialLocalizations, and the catalog's MaterialApp does not
          // put them inside the phone frame's own Navigator. Without them
          // the story asserts "No MaterialLocalizations found" and the
          // preview paints Flutter's red error screen.
          locale: const Locale('en'),
          delegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: canvas,
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child: ColoredBox(
              color: theme.colors.background,
              child: ClipRect(
                child: Navigator(
                  onGenerateRoute: (settings) => MaterialPageRoute<void>(
                    builder: (_) => isTablet && rail
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ShellNavRail(index: 0, onChange: (_) {}),
                              Expanded(
                                child: PaneMedia(
                                  width: canvas.width - ShellNavRail.width,
                                  left: false,
                                  inset: true,
                                  child: child,
                                ),
                              ),
                            ],
                          )
                        : child,
                    settings: settings,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // The mode badge rides INSIDE the frame so the current breakpoint is
    // visible while BROWSING — but it must never appear on a capture: the
    // `preview:` route (main.dart) is the clean-canvas surface the harness
    // and the pixel comparisons shoot, so the badge paints only outside it.
    final isPreview = WidgetbookState.maybeOf(context)?.previewMode ?? false;
    final withBadge = Stack(
      children: [
        Positioned.fill(child: frame),
        if (!isPreview) const CatalogLayoutBadge(),
      ],
    );
    if (isDesktop) return withBadge;
    final sized = SizedBox(
      width: canvas.width,
      height: canvas.height,
      child: withBadge,
    );
    return Center(
      child: isTablet ? FittedBox(fit: BoxFit.scaleDown, child: sized) : sized,
    );
  }
}
