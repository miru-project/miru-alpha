import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The Downloads area's empty state: the screen the user lands on when
/// nothing is downloading, nothing is queued and nothing is saved.
///
/// ## Why this is its own screen rather than three empty cards
///
/// The hub used to render its three sections ("Downloading", "Up Next",
/// "Recent Offline") with a thin empty card under each one, so an empty
/// downloads area showed three separate dead ends — three bordered boxes
/// each saying there is nothing, stacked under three headers whose buttons
/// ("Resume all", "Full Queue", "Offline Library") had nothing to act on.
/// That is the "Empty Box Syndrome": the screen spends its whole height
/// telling the user it has no content, and gives them no way forward.
///
/// A screen that depends on the user's own content should instead HIDE its
/// supporting chrome until that content exists, and give the emptiness one
/// clear, owned piece of the canvas.
///
/// So the empty hub keeps only the title bar and hands the rest of the
/// screen to this block: an icon, one headline, one line of guidance, and
/// the one action that actually works.
class DownloadsEmptyState extends StatelessWidget {
  const DownloadsEmptyState({
    super.key,
    required this.onBrowseExtensions,
  });

  /// Opens the extensions tab, which is where a download can be started.
  ///
  /// The downloads area cannot start a download by itself — the user picks
  /// a title on an extension's page and taps its download button — so the
  /// only honest action here is to send them back to where downloads are
  /// actually started.
  final VoidCallback onBrowseExtensions;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;

    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        // The block is centred in the space BELOW the title bar, and the
        // padding keeps it off the very top and the very bottom so it never
        // crowds either edge.
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // The icon is the primary visual element: a greyscale Forui
            // glyph on a raised surface, so it reads as a deliberate mark
            // rather than as a missing image.
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.muted,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Icon(
                  FLucideIcons.inbox,
                  size: 24,
                  color: colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'download.empty_title'.i18n,
              textAlign: TextAlign.center,
              style: typography.body.xl.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              // The guidance is one readable column, not a full-width
              // paragraph: at 330px a wider measure wraps into a ragged
              // three-line block.
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                'download.empty_body'.i18n,
                textAlign: TextAlign.center,
                style: typography.body.sm.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // The forui FButton's outer FTappable takes the FULL width it
            // is offered, so the button's tap box was the whole 364px row
            // even though the label was 145px wide. An explicit SizedBox
            // shrinks the tap box to the label, which is what a centred
            // button on a centred empty state should be.
            SizedBox(
              width: 180,
              child: FButton(
                // The one primary action on the screen, so it is the one
                // control that carries the primary weight.
                variant: .primary,
                size: .md,
                onPress: onBrowseExtensions,
                child: Text(
                  'download.empty_browse_extensions'.i18n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
