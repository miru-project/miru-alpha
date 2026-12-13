// The download preferences bottom sheet: the two LIVE controls composed
// from the settings page's OWN tiles —
//
// - the concurrency cap: [SettingsSliderTile] (badge in the row, tap opens
//   the dialog with the slider, commit on the dialog's Confirm —
//   applyOnConfirm so the cap's queue re-plan fires once, not per tick);
// - the network policy: [SettingsToggleTile] (the wifi-only switch,
//   committed on tap — the setting the download gate reads on every start).
//
// The sheet IS the control surface: nothing jumps to the settings section.
// Both tiles write through the same notifier/settings paths the settings
// page uses, so the two surfaces read one persisted value.
//
// The skeleton is forui's FTileGroup — the same widget the start-slot
// sheet and the switch-source sheet draw — so the three bottom sheets
// share one vocabulary and none of them hand-rolls a row.
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_slider_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/download_slots.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Opens the preferences sheet.
///
/// [maxConcurrent] seeds the slider; [onConcurrentChanged] receives the
/// confirmed cap (the host wires it to `notifier.setMaxConcurrent`, the
/// same write the settings page performs).
Future<void> showDownloadPrefsSheet(
  BuildContext context, {
  required int maxConcurrent,
  required ValueChanged<int> onConcurrentChanged,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    // A BOTTOM sheet's ratio must cap the HEIGHT only, but forui applies
    // it to the width too — an unconstrained width keeps the full-bleed
    // sheet the other download sheets draw.
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) => _DownloadPrefsSheet(
      maxConcurrent: maxConcurrent,
      onConcurrentChanged: onConcurrentChanged,
    ),
  );
}

class _DownloadPrefsSheet extends HookWidget {
  const _DownloadPrefsSheet({
    required this.maxConcurrent,
    required this.onConcurrentChanged,
  });

  final int maxConcurrent;
  final ValueChanged<int> onConcurrentChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // The cap is the sheet's LOCAL draft: the slider tile previews in its
    // dialog and the write lands in `onConcurrentChanged` (the host's
    // notifier call), so the sheet's badge stays honest with the persisted
    // value even after a previewed-but-never-confirmed drag.
    final draftCap = useState(maxConcurrent);
    // The policy writes through on tap — a switch has no confirm step —
    // reading the persisted setting so the sheet can never show a value
    // the gate disagrees with.
    final wifiOnly = useState(
      MiruSettings.getSettingSync<String>(
            SettingKey.downloadNetworkPolicy,
          ) ==
          'wifiOnly',
    );

    final group = FTileGroup(
      divider: .full,
      style: .delta(
        decoration: DecorationDelta.boxDelta(
          color: colors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: hubHairline(context)),
        ),
      ),
      children: [
        // The concurrency cap: the SETTINGS slider tile — badge in the
        // row, tap opens the slider dialog, commit on its Confirm. The
        // apply is the expensive one (a cap change re-plans the queue
        // over RPCs), so applyOnConfirm is on.
        SettingsSliderTile(
          title: 'download.prefs_concurrent_title'.i18n,
          subtitle: 'download.prefs_concurrent_hint'.i18n,
          value: downloadSlotsFraction(draftCap.value),
          min: 0,
          max: 1,
          stepPercentage: 1 / (kMaxDownloadSlots - kMinDownloadSlots),
          marks: [
            for (final fraction in downloadSlotTickFractions())
              FSliderMark(value: fraction),
          ],
          applyOnConfirm: true,
          isMobileLayout: true,
          valueLabel: (fraction) => '${downloadSlotsFromFraction(fraction)}',
          onChanged: (fraction) {
            draftCap.value = downloadSlotsFromFraction(fraction);
          },
        ),
        // Wi-Fi only: the SETTINGS switch tile — FSwitch in the row,
        // committed on tap.
        SettingsToggleTile(
          title: 'download.prefs_wifi_title'.i18n,
          subtitle: 'download.prefs_wifi_hint'.i18n,
          value: wifiOnly.value,
          isMobileLayout: true,
          onChanged: (value) {
            wifiOnly.value = value;
            MiruSettings.setSettingSync(
              SettingKey.downloadNetworkPolicy,
              value ? 'wifiOnly' : 'both',
            );
          },
        ),
      ],
    );

    return HubSheetScaffold(
      title: 'download.open_preferences'.i18n,
      subtitle: null,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: 'download.close_sheet'.i18n,
      // The sheet's Confirm bar: the cap the user dragged in the dialog is
      // written here, once, and the sheet closes.
      footer: FButton(
        onPress: () {
          if (draftCap.value != maxConcurrent) {
            onConcurrentChanged(draftCap.value);
          }
          Navigator.of(context).pop();
        },
        child: Text('common.confirm'.i18n),
      ),
      child: group,
    );
  }
}
