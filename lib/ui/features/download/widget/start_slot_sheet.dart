// The "both slots are busy" sheet: the user asked to start a waiting
// batch while every download slot is occupied.
//
// The design gives the choice three shapes, all honoured here: swap the
// batch in for a running occupant (the occupant moves to the front of the
// queue), queue the batch as next-in-line, or dismiss. Every option is a
// full-width tappable row — the same shape the queue's batch cards use —
// not a menu, because the choice is a commitment the user makes with a
// visible target, not a keyboard action.
import 'package:forui/forui.dart';
import 'package:flutter/widgets.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<void> showStartSlotSheet(
  BuildContext context, {
  required List<DownloadQueueBatch> occupants,
  required String targetTitle,
  required int extraTargets,
  required int slotCapacity,
  required void Function(String displaceBatchId) onSwapSlot,
  required VoidCallback onQueueNext,
  double? mainAxisMaxRatio = 9 / 16,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    mainAxisMaxRatio: mainAxisMaxRatio,
    // A BOTTOM sheet's ratio must cap the HEIGHT only, but forui applies
    // it to the width too (`maxWidth: constraints.maxWidth * ratio`), so
    // a phone-width sheet came out at 9/16 of the screen and every row
    // overflowed its box (the debug indicator painted under each row's
    // text). Unconstraining the width keeps the height cap and gives the
    // sheet the full screen width — the design's full-bleed sheet.
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) => _StartSlotSheet(
      occupants: occupants,
      targetTitle: targetTitle,
      extraTargets: extraTargets,
      slotCapacity: slotCapacity,
      onSwapSlot: onSwapSlot,
      onQueueNext: onQueueNext,
    ),
  );
}

class _StartSlotSheet extends StatelessWidget {
  const _StartSlotSheet({
    required this.occupants,
    required this.targetTitle,
    required this.extraTargets,
    required this.slotCapacity,
    required this.onSwapSlot,
    required this.onQueueNext,
  });

  final List<DownloadQueueBatch> occupants;
  final String targetTitle;

  /// How many ADDITIONAL selected batches ride along behind [targetTitle].
  final int extraTargets;
  final int slotCapacity;
  final void Function(String displaceBatchId) onSwapSlot;
  final VoidCallback onQueueNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;

    void choose(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    final title = slotCapacity == 2
        ? 'download.slots_busy_two'.i18n
        : 'download.slots_busy_many'.i18n.fill({'count': '$slotCapacity'});
    final subtitle = 'download.swap_subtitle_one'.i18n.fill({
      'title': targetTitle,
    });

    return HubSheetScaffold(
      title: title,
      subtitle: subtitle,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: 'common.close'.i18n,
      // forui's tile group: the card surface and the full-bleed hairlines
      // are its own, so the rows are FTiles in a group — the same widget
      // the settings page's groups are — rather than a hand-built stack.
      child: FTileGroup(
        divider: .full,
        style: .delta(
          decoration: DecorationDelta.boxDelta(
            color: colors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: hubHairline(context)),
          ),
        ),
        children: [
          for (var i = 0; i < occupants.length; i++)
            FTile(
              prefix: Icon(
                FLucideIcons.arrowLeftRight,
                size: 18,
                color: colors.mutedForeground,
              ),
              title: Text(
                'download.swap_slot_option'.i18n.fill({
                  'n': '${occupants[i].slotNumber ?? i + 1}',
                  'title': occupants[i].title,
                }),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              subtitle: Text(
                'download.swap_slot_hint'.i18n.fill({
                  'title': occupants[i].title,
                }),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              onPress: () => choose(() => onSwapSlot(occupants[i].id)),
            ),
          FTile(
            prefix: Icon(
              FLucideIcons.listOrdered,
              size: 18,
              color: colors.mutedForeground,
            ),
            title: Text('download.swap_next'.i18n),
            subtitle: Text('download.swap_next_hint'.i18n),
            onPress: () => choose(onQueueNext),
          ),
        ],
      ),
    );
  }
}
