import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_source_line.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One finished series in the offline library: cover, sources, format and the
/// saved footprint, tapping through to the series detail.
class DownloadLibraryRow extends StatelessWidget {
  const DownloadLibraryRow({
    super.key,
    required this.entry,
    required this.onTap,
  });

  final DownloadLibraryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return FTappable(
      onPress: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (entry.coverUrl.isEmpty)
              DownloadCoverPlaceholder(
                width: 40,
                height: 56,
                title: entry.title,
              )
            else
              ImageWidget(
                imageUrl: entry.coverUrl,
                width: 40,
                height: 56,
                borderRadius: 4,
                errChild: DownloadCoverPlaceholder(
                  width: 40,
                  height: 56,
                  title: entry.title,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: DownloadSourceLine(
                          package: entry.extLabel,
                          display: entry.extDisplay,
                        ),
                      ),
                      const SizedBox(width: 6),
                      SmallBadge(label: entry.formatLabel, dense: true),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${entry.countLabel} · ${formatBytes(entry.sizeBytes)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs2.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              FLucideIcons.chevronRight,
              size: 16,
              color: colors.mutedForeground,
            ),
          ],
        ),
      ),
    );
  }
}
