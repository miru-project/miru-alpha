import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A titled tile group, the same on phone and desktop.
class SettingGroup extends StatelessWidget {
  const SettingGroup({super.key, this.title, required this.children});

  /// `null` when it would only repeat the page title or the one row.
  final String? title;
  final List<FTileMixin> children;

  @override
  Widget build(BuildContext context) => FTileGroup(
    label: title == null ? null : Text(title!.i18n),
    children: children,
  );
}
