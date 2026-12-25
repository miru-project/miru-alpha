import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// Dark capsule floating in a cover's corner. The look Favorites and History
/// share; what it says is each page's own (type / score, how far you got).
class CoverIsland extends StatelessWidget {
  const CoverIsland({
    super.key,
    this.icon,
    this.label,
    this.iconColor = Colors.white,
    this.gap = 4,
    this.fontSize = 9,
  });

  final IconData? icon;
  final String? label;
  final Color iconColor;
  final double gap;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    // Solid dark: reads over any cover art.
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(160),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Icon(icon, size: fontSize + 1, color: iconColor),
        if (label case final label?) ...[
          if (icon != null) SizedBox(width: gap),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.xs.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: fontSize,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
