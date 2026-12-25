import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';

/// Theme for whatever is drawn straight on the canvas (page placeholder, page
/// error, chapter boundary): light or dark by [canvas], not by the app. A
/// light app on the black canvas otherwise paints black on black.
class ReaderCanvasTheme extends HookConsumerWidget {
  const ReaderCanvasTheme({
    super.key,
    required this.canvas,
    required this.child,
  });

  final MangaCanvasBackground canvas;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ambient = context.theme;
    final light = canvas == MangaCanvasBackground.light;
    final matches = (ambient.colors.brightness == Brightness.light) == light;
    final (base, primary, tint) = ref.watch(
      applicationControllerProvider.select(
        (s) => (s.baseColor, s.primaryColor, s.tintStrength),
      ),
    );
    final opposite = useMemoized(
      () => matches
          ? null
          : ref
                .read(applicationControllerProvider.notifier)
                .currentThemeData(
                  light ? 'light' : 'dark',
                  base,
                  primary,
                  tintStrength: tint,
                ),
      [matches, light, base, primary, tint],
    );
    // always wrapped: a changing tree shape would remount the pages
    return FTheme(data: opposite ?? ambient, child: child);
  }
}
