import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_source_line.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One finished series in the offline library: cover, sources, format and the
/// saved footprint, tapping through to the series detail.
///
/// The row's skeleton is the app's [MiruTile] — the same primitive the hub's
/// list rows use — so the library's rows, the queue's rows and the sheets'
/// rows all share one geometry (leading · title/subtitle · trailing) and
/// only the slot CONTENT is this feature's.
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
      child: MiruTile(
        padding: const EdgeInsets.all(12),
        // The cover SLOT: the placeholder under the network image, so the
        // artwork column never reads as empty space.
        leading: DownloadCover(
          url: entry.coverUrl,
          title: entry.title,
          width: 48,
          height: 68,
        ),
        title: Text(
          entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // The row's headline: one step up from the meta lines so the
          // series name leads the row (the design's 15px semibold title).
          style: typography.body.sm.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Flexible(
                  child: DownloadSourceLine(
                    package: entry.extLabel,
                    display: entry.extDisplay,
                  ),
                ),
                // Format as plain meta, not a bordered badge: the badge's
                // hairline read ~1.4:1 and made a fourth visual unit in a
                // two-line subtitle.
                Text(
                  ' · ${entry.formatLabel}',
                  style: typography.body.xs2.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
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
        trailing: Icon(
          FLucideIcons.chevronRight,
          size: 16,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}
