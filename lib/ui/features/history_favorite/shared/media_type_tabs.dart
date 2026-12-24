import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';

/// Icon-only media type filter for a header's trailing slot (user directive:
/// Video / Manga / Novel live in the header, not in a row of their own).
/// Null = all; tapping the selected type again clears it. Shared by
/// Favorites and History.
class MediaTypeTabs extends StatelessWidget {
  const MediaTypeTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ExtensionType? selected;
  final ValueChanged<ExtensionType?> onChanged;

  static const _tabs = <(ExtensionType?, IconData)>[
    (null, FLucideIcons.layers),
    (ExtensionType.bangumi, FLucideIcons.clapperboard),
    (ExtensionType.manga, FLucideIcons.bookOpen),
    (ExtensionType.fikushon, FLucideIcons.scrollText),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.muted.withAlpha(40),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (type, icon) in _tabs)
            FTappable(
              semanticsLabel: searchContentTypeLabel(type ?? ExtensionType.all),
              selected: type == selected,
              onPress: () => onChanged(type == selected ? null : type),
              // 44 hit box around a 40 face (U-44).
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: type == selected
                        ? colors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: type == selected
                        ? colors.primaryForeground
                        : colors.mutedForeground,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
