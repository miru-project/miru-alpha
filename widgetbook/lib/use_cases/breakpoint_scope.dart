import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// The platform variant a catalog story renders under.
///
/// The catalog runs on Linux, and forui resolves CONTROL SIZING against the
/// platform variant — not against `FThemeData.touch`, which only selects
/// which inherited style a widget receives. With the platform left at the
/// host's, every control took its DESKTOP metrics: a medium text field at
/// 36px instead of 44, a small button at 32 instead of 40, a small chip at
/// 32 instead of 36. The page still carried a phone's *width*, so it read as
/// a shrunken desktop layout rather than a mobile one.
///
/// The two knobs are independent and BOTH have to be set for a story to be
/// genuinely mobile:
///
/// * the theme twin (`touch` vs `desktop`) — colours, radii, typography;
/// * the platform variant — control heights, paddings, tap targets.
///
/// [touchPlatformVariant] / [desktopPlatformVariant] are the second knob.
const FPlatformVariant touchPlatformVariant = FPlatformVariant.android;

/// The desktop counterpart of [touchPlatformVariant].
const FPlatformVariant desktopPlatformVariant = FPlatformVariant.linux;

/// Pins a subtree to the platform variant its breakpoint calls for.
///
/// forui's [FTheme] always introduces its own [FAdaptiveScope], so a theme
/// nested inside another one RESETS the platform to the host's default —
/// a phone frame whose page wraps itself in an [FTheme] loses the touch
/// sizing no matter what the frame set. Every [FTheme] in a story subtree
/// must therefore carry the variant, and [breakpointScope] is the single
/// place that decides which one.
///
/// Wrap the STORY surface with this, so the variant reaches every control
/// below it:
///
/// ```dart
/// breakpointScope(
///   child: FTheme(data: touch, child: page),
///   breakpoint: CatalogBreakpoint.mobile,
/// )
/// ```
///
/// A story that renders its own [FTheme] deeper down still resets the
/// scope — pass [platform] to that [FTheme] as well.
class BreakpointScope extends StatelessWidget {
  const BreakpointScope({
    super.key,
    required this.child,
    this.breakpoint = CatalogBreakpoint.mobile,
  });

  final Widget child;

  /// The breakpoint this subtree renders at.
  final CatalogBreakpoint breakpoint;

  FPlatformVariant get platform => switch (breakpoint) {
    CatalogBreakpoint.mobile ||
    CatalogBreakpoint.tablet ||
    CatalogBreakpoint.tabletPortrait => touchPlatformVariant,
    CatalogBreakpoint.desktop => desktopPlatformVariant,
  };

  @override
  Widget build(BuildContext context) =>
      FBasicTheme(data: context.theme, platform: platform, child: child);
}

/// The breakpoints a catalog story can render at.
enum CatalogBreakpoint {
  /// Phone metrics: a 412-wide canvas with touch-sized controls.
  mobile,

  /// Tablet on its side: 1280x800, touch controls, nav rail.
  tablet,

  /// Tablet upright: 800x1280, scaled down to fit the canvas.
  tabletPortrait,

  /// Desktop metrics: the full window with desktop-sized controls.
  desktop,
}

/// Wraps [child] in a scope pinned to [breakpoint]'s platform variant.
///
/// The convenience form of [BreakpointScope] for the common case.
Widget breakpointScope(
  Widget child, {
  CatalogBreakpoint breakpoint = CatalogBreakpoint.mobile,
}) => BreakpointScope(breakpoint: breakpoint, child: child);
