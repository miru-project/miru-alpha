import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/cover_island.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// A title as the tracker keeps it: the user's score in the corner, how far in
/// at the cover's foot and under the title. Press finds it in the sources; ⋯
/// or right-click lists the rest.
class DesktopTrackingTile extends HookWidget {
  const DesktopTrackingTile({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.actions,
  });

  final DomainTrackingEntry entry;
  final VoidCallback onOpen;
  final List<ContextMenuAction> Function() actions;

  static const _gap = 10.0;

  /// Below the cover: gap, two title lines, the count when there is one.
  static double textHeight(BuildContext context, {required bool counted}) =>
      _gap + MediaQuery.textScalerOf(context).scale(counted ? 66 : 42);

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final button = useFPopoverController();
    final menuOpen = useListenableSelector(
      button,
      () => button.status.isForwardOrCompleted,
    );
    final done = entry.progress;
    final total = entry.total;
    final score = entry.score;
    final finished = done != null && total != null && done >= total;
    final muted = t.typography.body.xs.copyWith(
      color: t.colors.mutedForeground,
      height: 1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    List<FItemGroupMixin> menu(FPopoverController controller) => [
      FItemGroup(
        children: contextMenuItems(context, actions(), close: controller.hide),
      ),
    ];

    return FContextMenu(
      menuBuilder: (_, controller, _) => menu(controller),
      child: FTappable(
        semanticsLabel: [
          entry.title,
          if (done != null)
            '${'tracking.anilist.progress'.i18n} $done / ${total ?? '?'}',
          if (score != null)
            '${'tracking.anilist.score'.i18n} ${trackingScore(score)}',
        ].join(', '),
        onPress: onOpen,
        builder: (context, states, _) {
          final active =
              states.contains(FTappableVariant.hovered) ||
              states.contains(FTappableVariant.focused);
          Widget reveal({required bool shown, required Widget child}) =>
              AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: shown ? 1 : 0,
                child: IgnorePointer(ignoring: !shown, child: child),
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: t.style.borderRadius.lg,
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: t.style.borderRadius.lg,
                    border: Border.all(
                      color: active
                          ? t.colors.mutedForeground
                          : t.colors.border,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ImageWidget(
                        imageUrl: entry.cover ?? '',
                        fit: BoxFit.cover,
                        borderRadius: 0,
                        errChild: _NoCover(media: entry.media),
                        loadingChild: ColoredBox(color: t.colors.muted),
                      ),
                      // What a press does.
                      reveal(
                        shown: active,
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.4),
                          child: const Icon(
                            FLucideIcons.search,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (score != null)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: CoverIsland(
                            icon: FLucideIcons.star,
                            label: trackingScore(score),
                            fontSize: 11,
                          ),
                        ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: reveal(
                          shown: active || menuOpen,
                          child: FPopoverMenu(
                            control: .managed(controller: button),
                            menuAnchor: .topRight,
                            childAnchor: .bottomRight,
                            menuBuilder: (_, controller, _) => menu(controller),
                            child: DesktopCoverMenuButton(
                              onPress: button.toggle,
                            ),
                          ),
                        ),
                      ),
                      if (done != null &&
                          done > 0 &&
                          total != null &&
                          !finished)
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: FDeterminateProgress(
                            value: done / total,
                            // White on dark: the theme's own pair fades on art.
                            style: .delta(
                              constraints: const BoxConstraints.tightFor(
                                height: 4,
                              ),
                              trackDecoration: .shapeDelta(
                                color: Colors.black.withValues(alpha: 0.6),
                              ),
                              fillDecoration: const .shapeDelta(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: _gap),
              Text(
                entry.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
              // Nothing known yet: a lone 0 says nothing.
              if (done != null && (done > 0 || total != null)) ...[
                const SizedBox(height: 4),
                Row(
                  spacing: 4,
                  children: [
                    if (finished)
                      Icon(FLucideIcons.check, size: 12, color: muted.color),
                    Flexible(
                      child: Text(
                        '$done / ${total ?? '?'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: muted,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The title stands right below: the kind is enough.
class _NoCover extends StatelessWidget {
  const _NoCover({required this.media});

  final TrackingMedia media;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.theme.colors.muted,
    child: Icon(
      media == TrackingMedia.manga
          ? FLucideIcons.bookOpen
          : FLucideIcons.clapperboard,
      size: 28,
      color: context.theme.colors.mutedForeground,
    ),
  );
}
