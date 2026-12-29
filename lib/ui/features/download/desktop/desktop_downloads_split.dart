import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The list alone until a title is picked; then its panel opens beside it,
/// with a divider to drag. A narrow window shows one at a time.
class DownloadsSplit extends HookWidget {
  const DownloadsSplit({
    super.key,
    required this.picked,
    required this.list,
    required this.detail,
  });

  final bool picked;
  final Widget list;
  final Widget Function(BuildContext context, bool wide) detail;

  static const _minList = 320.0;
  static const _minPanel = 380.0;

  @override
  Widget build(BuildContext context) {
    // list's share of the width, remembered
    final share = useState(
      double.tryParse(
            MiruSettings.getSetting<String>(SettingKey.downloadsSplit) ?? '',
          ) ??
          0.6,
    );
    // own controller: a progress tick must not cut a drag short
    final controller = useMemoized(
      () => FResizableController(
        onResizeEnd: (regions) {
          final list = regions.first.extent;
          share.value = list.current / list.total;
          MiruSettings.setSettingSync(
            SettingKey.downloadsSplit,
            share.value.toStringAsFixed(3),
          );
        },
      ),
    );
    useEffect(() => controller.dispose, [controller]);
    // same list on both sides of the switch: scroll position stays
    final listKey = useMemoized(GlobalKey.new);
    final keyed = KeyedSubtree(key: listKey, child: list);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        if (!picked) return keyed;
        if (width < _minList + _minPanel + 60) return detail(context, false);
        int part(double pixels) => (pixels / width * 1000).ceil();
        final flex = (share.value * 1000).round().clamp(
          part(_minList),
          1000 - part(_minPanel),
        );
        return FResizable(
          axis: .horizontal,
          control: .managed(controller: controller),
          children: [
            .flex(
              flex: flex,
              minFlex: part(_minList),
              builder: (_, _, _) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: keyed,
              ),
            ),
            .flex(
              flex: 1000 - flex,
              minFlex: part(_minPanel),
              builder: (context, _, _) => Padding(
                padding: const EdgeInsets.only(left: 16),
                child: detail(context, true),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Closes the panel: back where it covers the list, else a cross.
class PanelCloseButton extends StatelessWidget {
  const PanelCloseButton({
    super.key,
    required this.wide,
    required this.onPress,
  });

  final bool wide;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final label = (wide ? 'common.close' : 'common.back').i18n;
    return FTooltip(
      tipBuilder: (_, _) => Text(label),
      child: FButton.icon(
        variant: .ghost,
        size: .sm,
        semanticsLabel: label,
        onPress: onPress,
        child: Icon(wide ? FLucideIcons.x : FLucideIcons.arrowLeft),
      ),
    );
  }
}
