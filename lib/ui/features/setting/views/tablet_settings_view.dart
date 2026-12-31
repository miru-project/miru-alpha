import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_section_view.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_settings_view.dart';

/// Tablet on its side: the phone's list, and the picked section beside it.
class TabletSettingsView extends HookWidget {
  const TabletSettingsView({super.key, required this.initial});

  /// The route's section; the list itself opens on the first one.
  final SideBarName initial;

  static const double _listWidth = 380;

  @override
  Widget build(BuildContext context) {
    final picked = useState(
      initial == SideBarName.general ? SideBarName.appearance : initial,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: _listWidth,
          child: PaneMedia(
            width: _listWidth,
            right: false,
            child: MobileSettingsView(
              selected: picked.value,
              onSelect: (name) => picked.value = name,
            ),
          ),
        ),
        SizedBox(
          width: 1,
          child: ColoredBox(color: context.theme.colors.border),
        ),
        Expanded(
          child: PaneMedia(
            width: MediaQuery.widthOf(context) - _listWidth - 1,
            left: false,
            child: PaneRoot(
              child: MobileSectionView(
                key: ValueKey(picked.value),
                name: picked.value,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
