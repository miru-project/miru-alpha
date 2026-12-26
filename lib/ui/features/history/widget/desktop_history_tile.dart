import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_menu.dart';
import 'package:miru_alpha/ui/features/history/widget/history_shared.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/display_title.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/cover_island.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Cover twin of [DesktopHistoryRow]: the day in the corner, how far in at the
/// cover's foot, the episode under the title. Press resumes; ⋯ or right-click lists the rest.
class DesktopHistoryTile extends HookConsumerWidget {
  const DesktopHistoryTile({
    super.key,
    required this.item,
    required this.source,
  });

  final History item;
  final ExtensionMeta? source;

  static const _gap = 10.0;

  /// Below the cover: gap, two title lines, the episode line.
  static double textBlockHeight(BuildContext context) =>
      _gap + MediaQuery.textScalerOf(context).scale(66);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final button = useFPopoverController();
    final menuOpen = useListenableSelector(
      button,
      () => button.status.isForwardOrCompleted,
    );
    final progress = historyProgress(item);
    final showBar = progress > 0 && !isHistoryFinished(item);
    List<FItemGroupMixin> menu(FPopoverController controller) =>
        desktopHistoryMenu(
          context,
          ref,
          item: item,
          source: source,
          close: controller.hide,
        );

    return FContextMenu(
      menuBuilder: (_, controller, _) => menu(controller),
      child: FTappable(
        semanticsLabel: [
          displayTitle(item.title),
          historyEpisodeLine(item),
          ?historyProgressLabel(item),
        ].join(', '),
        onPress: () => resumeHistory(context, ref, item),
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
              Expanded(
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
                        imageUrl: item.cover ?? '',
                        fit: BoxFit.cover,
                        borderRadius: 0,
                        errChild: DesktopNoCover(
                          title: displayTitle(item.title),
                          type: item.extensionType,
                        ),
                        loadingChild: ColoredBox(color: t.colors.muted),
                      ),
                      // What a press does.
                      reveal(
                        shown: active,
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.4),
                          child: const Icon(
                            FLucideIcons.play,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        right: 40,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: CoverIsland(
                            label: historyDay(context, item.date),
                            fontSize: 11,
                          ),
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
                      if (showBar)
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: FDeterminateProgress(
                            value: progress,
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
              SizedBox(
                height: textBlockHeight(context) - _gap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      displayTitle(item.title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    HistoryPhrase(
                      lead: historyEpisodeLine(item),
                      tail: historyProgressLabel(item),
                      style: t.typography.body.xs.copyWith(
                        color: t.colors.mutedForeground,
                        // An ellipsised line is clipped to its box: the tight
                        // default cuts descenders.
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
