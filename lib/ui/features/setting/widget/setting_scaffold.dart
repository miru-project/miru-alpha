import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/index.dart';

class SettingScaffold extends StatelessWidget {
  const SettingScaffold({super.key, required this.child, required this.title});
  final Widget child;
  final String title;
  @override
  Widget build(BuildContext context) {
    return MiruScaffold.mobile(
      resizeToAvoidBottomInset: false,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetNested.back(title: title.i18n),
        ),
      ],
      snapSheet: const [],
      body: child,
    );
  }
}
