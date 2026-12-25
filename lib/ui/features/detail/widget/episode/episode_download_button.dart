import 'package:forui_hooks/forui_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_menu.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_glyph.dart';

/// Episode lists: no slide-across press. The group recognizer only sees
/// FTappables, so a held or drifting press on a row's download button fell
/// through to the row and opened the episode.
FTileGroupStyleDelta get episodeTileGroupStyle =>
    .delta(slideableTiles: .delta([.base(false)]));

/// The detail page's own list: plain rows on the page, no box.
FTileGroupStyleDelta get flatEpisodeGroupStyle => .delta(
  slideableTiles: .delta([.base(false)]),
  decoration: const .value(BoxDecoration()),
);

/// Download phrase in a row's details (live: rebuilds on progress only).
class EpisodeDownloadStatusText extends ConsumerWidget {
  const EpisodeDownloadStatusText({
    super.key,
    required this.target,
    this.lead = false,
  });

  final EpisodeDownloadTarget target;

  /// Prefix a separator after the read status.
  final bool lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(episodeDownloadProvider(target.ref));
    final label = episodeDownloadLabel(d);
    if (label == null) return const SizedBox.shrink();
    final colors = context.theme.colors;
    return Text(
      lead ? '·  $label' : label,
      style: TextStyle(
        color: d.phase == EpisodeDownloadPhase.failed
            ? colors.destructive
            : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Glyph button: download when idle, otherwise the action menu. Absorbs its
/// own tap so a row's onPress never fires underneath.
class EpisodeDownloadButton extends HookConsumerWidget {
  const EpisodeDownloadButton({
    super.key,
    required this.target,
    this.extent = 44,
    this.glyph = 18,
    this.onLeave,
    this.onMenu,
    this.alignment = Alignment.center,
    this.menuOnly = false,
  });

  final EpisodeDownloadTarget target;

  /// Hit box (44 touch, 32 desktop).
  final double extent;
  final double glyph;

  /// Runs before a menu action opens another page.
  final VoidCallback? onLeave;

  /// Opens the row's own lifted menu instead of a popover (mobile).
  final VoidCallback? onMenu;

  /// Of the glyph in its hit box; end where the box closes a flat row.
  final AlignmentGeometry alignment;

  /// Always [onMenu], under ⋮ while there is no download: one button for all a
  /// row can do, and saved rows stand out among the plain ones.
  final bool menuOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(episodeDownloadProvider(target.ref));
    final controller = useFPopoverController();
    final idle = d.phase == EpisodeDownloadPhase.none;
    final label = idle
        ? (menuOnly ? 'home.more_actions'.i18n : 'detail.dl_download'.i18n)
        : episodeDownloadLabel(d) ?? '';
    final button = Semantics(
      button: true,
      label: label,
      child: FTooltip(
        tipBuilder: (_, _) => Text(label),
        child: FTappable(
          behavior: HitTestBehavior.opaque,
          onPress: switch (d.phase) {
            EpisodeDownloadPhase.none when !menuOnly => () {
              context.theme.hapticFeedback.selectionClick();
              EpisodeDownloadActions.start(context, ref, target);
            },
            EpisodeDownloadPhase.preparing => () {},
            _ => onMenu ?? controller.toggle,
          },
          child: SizedBox.square(
            dimension: extent,
            child: Align(
              alignment: alignment,
              child: idle && menuOnly
                  ? Icon(
                      FLucideIcons.ellipsisVertical,
                      size: glyph,
                      color: context.theme.colors.mutedForeground,
                    )
                  : EpisodeDownloadGlyph(d: d, size: glyph),
            ),
          ),
        ),
      ),
    );
    if (onMenu != null) return button;
    return FPopoverMenu(
      control: .managed(controller: controller),
      menuAnchor: .topRight,
      childAnchor: .bottomRight,
      menu: episodeDownloadMenu(
        context,
        ref,
        target: target,
        d: d,
        close: controller.hide,
        onLeave: onLeave,
      ),
      child: button,
    );
  }
}
