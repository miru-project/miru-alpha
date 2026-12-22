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
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/utils/download/download_slots.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// The Download settings section (`/settings/general/download`).
///
/// Follows the exact structure of [SettingGeneral]: a plain [ListView] of
/// [SettingGroup]s whose tiles all receive the same `isMobileLayout` flag —
/// the mobile page passes `true`, the desktop section body `false`. The
/// padding is the sibling sections' bottom-40 too: [MiruListView] adds the
/// tab pages' side/status-bar/bottom-nav clearance, which under the settings
/// scaffold doubled the status-bar inset and left 190px of dead space above
/// nothing.
class SettingDownload extends HookConsumerWidget {
  const SettingDownload({super.key, this.isMobileLayout = false});

  final bool isMobileLayout;

  /// The quality ladder the picker offers. These are the labels the download
  /// sheet's own ladder carries for HLS streams; `nearest()` resolves the
  /// stored label to the closest available rung per release.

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
    final hideMissing = MiruSettings.getSettingSync<bool>(
      SettingKey.hideMissingDownloads,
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

    return ListView(
      // General/Player/Log use a bare ListView with just the scroll floor:
      // the section lives under the settings scaffold's own header, not a
      // tab shell, so MiruListView's side/status-bar/bottom-nav paddings
      // mis-indented the groups and parked 190px of dead space at the end.
      padding: .fromLTRB(0, 0, 0, 40),
      children: [
        // STORAGE: where artifacts are written. The picker is the same flow
        // the first-run gate uses, so both paths land on identical state.
        SettingGroup(
          isMobileLayout: isMobileLayout,
          title: 'settings.group_storage',
          children: [
            SettingsInputTile(
              isMobileLayout: isMobileLayout,
              title: 'settings.download_directory'.i18n,
              subtitle: 'settings.download_directory_information'.i18n,
              initialValue: downloadPath,
              hintText: 'settings.download_directory_unset'.i18n,
              // Mobile: the tap goes straight to the system picker, seeded
              // at the current path. Desktop never fires onTap — it edits
              // through its inline text field.
              onTap: () => pickDirectory(),
              onChanged: (value) {
                MiruSettings.setSettingSync(SettingKey.downloadPath, value);
              },
            ),
          ],
        ),
        // NETWORK: the download network policy — three states, not a toggle.
        // A phone normally holds BOTH interfaces at once, and "wifi only"
        // must then still download (over the wifi path), not stall. The
        // pipeline gate re-reads this at every queue and retry point; the
        // hub's guardrail strip is the shortcut here.
        SettingGroup(
          isMobileLayout: isMobileLayout,
          title: 'settings.group_network',
          children: [
            SettingsRadiosTile.detailed(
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
                MiruSettings.setSettingSync(
                  SettingKey.downloadNetworkPolicy,
                  value,
                );
              },
            ),
          ],
        ),
        // VIDEO: the preferred quality — the ladder rung the download sheet
        // preselects. The stored value is a quality LABEL ("1080p"); the
        // sheet resolves it to the NEAREST rung at or below that height per
        // release, so a 360p-only source still downloads something. Empty =
        // always open at the top rung.
        SettingGroup(
          isMobileLayout: isMobileLayout,
          title: 'settings.group_video',
          children: [
            SettingsRadiosTile.detailed(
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
            ),
          ],
        ),
        // QUEUE: the concurrency cap (1..8, one stop per value) — the provider
        // pushes the new cap to the backend scheduler on commit (mobile:
        // Confirm; desktop: drag release), so a running queue re-plans once
        // per gesture instead of on every drag tick — and the hide-missing
        // toggle.
        SettingGroup(
          isMobileLayout: isMobileLayout,
          title: 'settings.group_queue',
          children: [
            SettingsSliderTile(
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
              valueLabel: (fraction) =>
                  '${downloadSlotsFromFraction(fraction)}',
              onChanged: (fraction) => notifier.setMaxConcurrent(
                downloadSlotsFromFraction(fraction),
              ),
            ),
            SettingsToggleTile(
              isMobileLayout: isMobileLayout,
              title: 'settings.hide_missing_downloads'.i18n,
              subtitle: 'settings.hide_missing_downloads_hint'.i18n,
              value: hideMissing,
              onChanged: (v) {
                MiruSettings.setSettingSync(
                  SettingKey.hideMissingDownloads,
                  v.toString(),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
