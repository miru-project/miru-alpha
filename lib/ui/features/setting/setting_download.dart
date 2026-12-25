import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_input_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_radios_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_slider_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/download/download_slots.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// The Download settings section (`/settings/general/download`).
///
/// Desktop: one card per topic. Mobile: a single group.
class SettingDownload extends HookConsumerWidget {
  const SettingDownload({super.key, this.isMobileLayout = false});

  final bool isMobileLayout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The settings store is a static map with no listeners; watching the
    // write-revision counter is what re-reads every value here after a
    // control (this page's or another surface's) persists one.
    ref.watch(settingsRevisionProvider);
    final notifier = ref.read(downloadProvider.notifier);
    final concurrent = MiruSettings.getSettingSync<int>(
      SettingKey.downloadConcurrent,
    );
    final downloadPath = MiruSettings.getSettingSync<String>(
      SettingKey.downloadPath,
    );
    final policy = downloadNetworkPolicy();
    final downloadQuality = MiruSettings.getSettingSync<String>(
      SettingKey.downloadQuality,
    );

    Future<void> pickDirectory() async {
      // Android: file_picker's dir intent carries no initial location (its
      // Dart API drops initialDirectory on pickDirectory), so the system
      // picker never opened at the saved path. The MainActivity shim starts
      // the same SAF picker with the URI built from the stored path and
      // returns the picked tree URI; every other platform uses the plugin.
      if (Platform.isAndroid) {
        try {
          final raw = await const MethodChannel('miru.alpha/pickDirectory')
              .invokeMethod<String>('pick', {'initialPath': downloadPath});
          if (raw == null) return;
          final path = directoryPickerUriToPath(Uri.parse(raw));
          if (path != null && path.isNotEmpty) {
            MiruSettings.setSettingSync(SettingKey.downloadPath, path);
          }
        } on PlatformException {
          return;
        } on MissingPluginException {
          // Older build without the shim: fall through to the plugin.
        }
      }
      final result = await FilePicker.pickDirectory(
        initialDirectory: downloadPath.isEmpty ? null : downloadPath,
      );
      if (result == null) return;
      final path = directoryPickerUriToPath(result);
      if (path == null) return;
      MiruSettings.setSettingSync(SettingKey.downloadPath, path);
    }

    // Picker = the first-run gate's flow.
    final directory = SettingsInputTile(
      isMobileLayout: isMobileLayout,
      title: 'settings.download_directory'.i18n,
      // phone row has no text field: the path is its subtitle
      subtitle: isMobileLayout && downloadPath.isNotEmpty
          ? downloadPath
          : 'settings.download_directory_information'.i18n,
      initialValue: downloadPath,
      hintText: 'settings.download_directory_unset'.i18n,
      // Mobile: the tap goes straight to the system picker, seeded
      // at the current path. Desktop never fires onTap — it edits
      // through its inline text field.
      onTap: () => pickDirectory(),
      onChanged: (value) {
        MiruSettings.setSettingSync(SettingKey.downloadPath, value);
      },
    );
    // Three states: a phone holds both interfaces at once, "wifi only" must
    // still download then. The pipeline gate re-reads it at every retry.
    final network = SettingsRadiosTile.detailed(
      isMobileLayout: isMobileLayout,
      title: 'settings.network_policy'.i18n,
      subtitle: 'settings.network_policy_information'.i18n,
      value: policy.name,
      entry: [
        for (final option in DownloadNetworkPolicy.values)
          RadioTileEntry(
            value: option.name,
            title: downloadNetworkPolicyName(option),
          ),
      ],
      onChanged: (value) {
        MiruSettings.setSettingSync(SettingKey.downloadNetworkPolicy, value);
      },
    );
    // Stored as a label ("1080p"), resolved per release to the nearest rung
    // at or below; empty = sheet opens on the top one.
    final quality = SettingsRadiosTile.detailed(
      isMobileLayout: isMobileLayout,
      title: 'settings.preferred_quality'.i18n,
      subtitle: 'settings.preferred_quality_information'.i18n,
      // '' (always ask) must be the tile's PRESET too, or the row
      // renders an empty value slot until the user picks one.
      value: downloadQuality,
      entry: [
        const RadioTileEntry(
          value: '',
          title: 'settings.preferred_quality_unset',
        ),
        for (final option in downloadQualityOptions)
          RadioTileEntry(value: option, title: option),
      ],
      onChanged: (value) {
        MiruSettings.setSettingSync(SettingKey.downloadQuality, value);
      },
    );
    // 1..8; pushed to the scheduler once per gesture.
    final slots = SettingsSliderTile(
      title: 'download.max_concurrent'.i18n,
      subtitle: 'download.max_concurrent_hint'.i18n,
      // The tile's `value` is a FRACTION of min..max (every other
      // call site passes 0..1) — feeding the raw slot count here
      // reads as a percentage of an unrelated range.
      value: downloadSlotsFraction(concurrent),
      min: 0,
      max: 1,
      stepPercentage: 1 / (kMaxDownloadSlots - kMinDownloadSlots),
      marks: [
        for (final fraction in downloadSlotTickFractions())
          FSliderMark(value: fraction),
      ],
      // Commit-on-confirm: each apply re-plans the whole queue over
      // RPCs, so a drag that fires per tick both costs a round-trip
      // per pixel and visibly stops/starts transfers mid-drag.
      applyOnConfirm: true,
      isMobileLayout: isMobileLayout,
      valueLabel: (fraction) => '${downloadSlotsFromFraction(fraction)}',
      onChanged: (fraction) =>
          notifier.setMaxConcurrent(downloadSlotsFromFraction(fraction)),
    );

    return ListView(
      // section page: header owns the insets, only a scroll floor here
      padding: const .only(bottom: 40),
      children: isMobileLayout
          ? [
              // four rows, one group: no label repeating its only row
              FTileGroup(children: [directory, network, quality, slots]),
            ]
          : [
              SettingGroup(
                title: 'settings.group_storage',
                children: [directory],
              ),
              SettingGroup(
                title: 'settings.group_network',
                children: [network],
              ),
              SettingGroup(title: 'settings.group_video', children: [quality]),
              SettingGroup(title: 'settings.group_queue', children: [slots]),
            ],
    );
  }
}
