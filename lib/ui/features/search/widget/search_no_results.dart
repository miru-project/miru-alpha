import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The zero-result state: a search glyph (not a slashed image), a balanced
/// message, and a filled primary CTA — the recovery action was a faint ghost
/// outline that read as low-priority.
class SearchNoResults extends StatelessWidget {
  const SearchNoResults({super.key, required this.query, this.onClear});

  final String query;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.searchX, size: 40, color: colors.mutedForeground),
            const SizedBox(height: 12),
            Text(
              'search.no_results'.i18n.fill({'query': query}),
              textAlign: TextAlign.center,
              style: typography.body.lg.copyWith(color: colors.mutedForeground),
            ),
            const SizedBox(height: 16),
            FButton(onPress: onClear, child: Text('search.clear_search'.i18n)),
          ],
        ),
      ),
    );
  }
}
