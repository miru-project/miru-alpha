import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The auto-sync footer: a switch gating the automatic tracker update the
/// player performs when an episode finishes.
class TrackerAutoSyncFooter extends StatefulWidget {
  const TrackerAutoSyncFooter({super.key, required this.video});

  final bool video;

  @override
  State<TrackerAutoSyncFooter> createState() => _AutoSyncFooterState();
}

class _AutoSyncFooterState extends State<TrackerAutoSyncFooter> {
  late bool _enabled = MiruSettings.getSettingSync<bool>(
    SettingKey.autoTracking,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.video
                  ? 'tracking.auto_sync'.i18n
                  : 'tracking.auto_sync_chapter'.i18n,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.sm.copyWith(
                color: colors.foreground,
              ),
            ),
          ),
          FSwitch(
            value: _enabled,
            onChange: (value) {
              setState(() => _enabled = value);
              MiruSettings.setSettingSync(
                SettingKey.autoTracking,
                value ? 'true' : 'false',
              );
            },
          ),
        ],
      ),
    );
  }
}
