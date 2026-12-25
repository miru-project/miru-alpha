import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A page that failed to load: cause + Retry, in the page's own slot so the
/// strip does not collapse.
class MangaPageError extends StatelessWidget {
  const MangaPageError({
    super.key,
    required this.aspectRatio,
    required this.onRetry,
  });

  final double aspectRatio;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Center(
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                FLucideIcons.cloudAlert,
                size: 24,
                color: colors.mutedForeground,
              ),
              const SizedBox(height: 8),
              Text(
                'reader.manga.page_load_failed'.i18n,
                textAlign: TextAlign.center,
                style: context.theme.typography.body.sm.copyWith(
                  color: colors.foreground,
                ),
              ),
              const SizedBox(height: 16),
              FButton(
                variant: .outline,
                mainAxisSize: .min,
                onPress: onRetry,
                prefix: const Icon(FLucideIcons.rotateCw),
                child: Text('reader.manga.chapter_load_failed_retry'.i18n),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
