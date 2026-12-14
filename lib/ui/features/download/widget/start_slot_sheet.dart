// The "which slot does this replace?" sheet: the user asked to start a
// waiting batch and every slot's identity is taken.
//
// The design gives the choice two shapes, both honoured here: swap the
// batch in for an occupant (the occupant moves to the front of the queue),
// or queue the batch as next-in-line. Every option is a full-width
// tappable row — the same shape the queue's batch cards use — not a menu,
// because the choice is a commitment the user makes with a visible target,
// not a keyboard action.
//
// EVERY occupant is listed, the HELD (paused) ones too: a paused card
// still holds its slot's identity, so the user must be able to say which
// one the started batch replaces.
import 'package:forui/forui.dart';
import 'package:flutter/widgets.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<void> showStartSlotSheet(
  BuildContext context, {
  required List<DownloadQueueBatch> occupants,
  required String targetTitle,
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
    required this.slotCapacity,
    required this.onSwapSlot,
    required this.onQueueNext,
  });

  final List<DownloadQueueBatch> occupants;
  final String targetTitle;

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

    // The title says what the sheet is actually about: every slot's
    // identity is taken, so the choice is which occupant to displace.
    final String title;
    if (slotCapacity == 2) {
      title = 'download.slots_busy_two'.i18n;
    } else {
      title = 'download.slots_busy_many'.i18n.fill({'count': '$slotCapacity'});
    }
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
          // Only the swap-slot and queue-next rows: every occupant the
          // user could swap in for is listed, and queue-next displaces
          // nobody at all.
          for (var i = 0; i < occupants.length; i++)
            FTile(
              prefix: Icon(
                FLucideIcons.arrowLeftRight,
                size: 18,
                color: occupants[i].paused
                    ? hubWarning(context)
                    : colors.mutedForeground,
              ),
              title: Text(
                'download.swap_slot_option'.i18n.fill({
                  'n': '${occupants[i].slotNumber ?? i + 1}',
                  'title': occupants[i].title,
                }),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              // A HELD occupant says so: the row is the same swap, but the
              // work it names is paused, not transferring.
              subtitle: Text(
                occupants[i].paused
                    ? 'download.swap_slot_hint_paused'.i18n.fill({
                        'title': occupants[i].title,
                      })
                    : 'download.swap_slot_hint'.i18n.fill({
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
