import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/html_text.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A quiet line or two of what the title is; tap for all of it.
class DetailSynopsis extends StatelessWidget {
  const DetailSynopsis({
    super.key,
    required this.desc,
    required this.lines,
    required this.onPress,
  });

  final String? desc;

  /// Two for a title that is new to the user, one after that.
  final int lines;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final text = desc?.trim() ?? '';
    final style = context.theme.typography.body.sm.copyWith(
      color: colors.mutedForeground,
      height: 1.45,
    );
    return FTappable(
      semanticsLabel: 'detail.about'.i18n,
      onPress: onPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: text.isEmpty
                  ? Text('detail.about'.i18n, style: style)
                  : Text.rich(
                      htmlToSpan(text, style: style),
                      maxLines: lines,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            Icon(
              FLucideIcons.chevronRight,
              size: 18,
              color: colors.mutedForeground,
            ),
          ],
        ),
      ),
    );
  }
}
