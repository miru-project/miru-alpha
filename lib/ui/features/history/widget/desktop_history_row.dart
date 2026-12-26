import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_menu.dart';
import 'package:miru_alpha/ui/features/history/widget/history_shared.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/display_title.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// One series in fixed columns: cover + title + episode, how far, source,
/// when, ⋯. Press resumes; right-click opens the ⋯ menu at the pointer.
class DesktopHistoryRow extends HookConsumerWidget {
  const DesktopHistoryRow({
    super.key,
    required this.item,
    required this.source,
    this.compact = false,
  });

  final History item;

  /// Null when its extension is gone.
  final ExtensionMeta? source;

  /// Narrow window: the source joins the episode line.
  final bool compact;

  /// Row's own side padding: hosts pull it out of the page gutter, so covers
  /// sit on the page's edge and only the hover fill reaches past it.
  static const inset = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    // 1.5: an ellipsised line is clipped to its box, descenders with it.
    final muted = body.xs.copyWith(color: colors.mutedForeground, height: 1.5);
    final hovered = useState(false);
    final focused = useState(false);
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
      child: FItem.raw(
        style: const .delta(
          padding: .value(EdgeInsets.zero),
          rawContentStyle: .delta(
            padding: .value(.symmetric(horizontal: inset, vertical: 8)),
            prefixIconSpacing: 16,
          ),
        ),
        semanticsLabel: [
          displayTitle(item.title),
          historyEpisodeLine(item),
          ?historyProgressLabel(item),
        ].join(', '),
        onHoverChange: (v) => hovered.value = v,
        onFocusChange: (v) => focused.value = v,
        onPress: () => resumeHistory(context, ref, item),
        prefix: _Cover(item: item, active: hovered.value || focused.value),
        child: Row(
          children: [
            // Shares, not fixed widths: no void beside the title when wide.
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayTitle(item.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body.sm.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  HistoryPhrase(
                    lead: historyEpisodeLine(item),
                    tail: compact
                        ? source?.name ?? 'favorite.source_missing'.i18n
                        : null,
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: compact ? 120 : 184,
              child: _Progress(item: item),
            ),
            if (!compact) ...[
              const SizedBox(width: 24),
              Expanded(flex: 2, child: DesktopSourceLine(meta: source)),
            ],
            const SizedBox(width: 24),
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(76),
              child: Text(
                historyWhen(context, item.date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: muted.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 12),
            FPopoverMenu(
              menuAnchor: .topRight,
              childAnchor: .bottomRight,
              menuBuilder: (_, controller, _) => menu(controller),
              builder: (_, controller, _) => FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: 'home.more_actions'.i18n,
                onPress: controller.toggle,
                child: Icon(
                  FLucideIcons.ellipsis,
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A play glyph on hover / focus: what a press does.
class _Cover extends StatelessWidget {
  const _Cover({required this.item, required this.active});

  final History item;
  final bool active;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      DownloadCover(
        url: item.cover ?? '',
        title: displayTitle(item.title),
        width: 40,
        height: 60,
        fit: BoxFit.cover,
      ),
      Positioned.fill(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: active ? 1 : 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(FLucideIcons.play, size: 18, color: Colors.white),
          ),
        ),
      ),
    ],
  );
}

/// "12m left" over its bar; a finished episode is a check and no bar.
class _Progress extends StatelessWidget {
  const _Progress({required this.item});

  final History item;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final finished = isHistoryFinished(item);
    final progress = historyProgress(item);
    final label = historyProgressLabel(item);
    if (label == null) return const SizedBox.shrink();
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.xs.copyWith(
        color: colors.mutedForeground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    if (finished) {
      return Row(
        spacing: 6,
        children: [
          Icon(FLucideIcons.check, size: 14, color: colors.mutedForeground),
          Flexible(child: text),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        text,
        const SizedBox(height: 6),
        FDeterminateProgress(
          value: progress,
          // Hairline of the row, as on the phone: 3 vs stock 6.
          style: const .delta(constraints: BoxConstraints.tightFor(height: 3)),
        ),
      ],
    );
  }
}
