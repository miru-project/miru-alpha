import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A reader's title as the way to the title's page.
/// Plain [child] without [onPress].
class TitleLink extends StatelessWidget {
  const TitleLink({super.key, required this.child, required this.onPress});

  final Widget child;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final onPress = this.onPress;
    if (onPress == null) return child;
    return Semantics(
      button: true,
      hint: 'history_tools.go_to_detail'.i18n,
      child: FTappable(
        behavior: HitTestBehavior.opaque,
        onPress: () {
          context.theme.hapticFeedback.selectionClick();
          onPress();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: child,
          ),
        ),
      ),
    );
  }
}
