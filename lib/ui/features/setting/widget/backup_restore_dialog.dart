import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/data/services/backup_service.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/setting/view_models/backup_view_model.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/ui/features/setting/widget/backup_sheets.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/date_format.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

typedef RestoreChoice = ({RestoreParts parts, bool replace});

/// What the backup holds and which of it to restore; null = cancelled. A
/// bottom sheet on the phone, a dialog on desktop.
Future<RestoreChoice?> showRestoreDialog(
  BuildContext context,
  proto.BackupInfo info,
) => DeviceUtil.isMobileLayout(context)
    ? showBackupSheet(context, (_) => _RestoreForm(info: info))
    : showMiruDialog<RestoreChoice>(
        context: context,
        builder: (context, style, animation) => _RestoreForm(
          info: info,
          dialog: (style: style, animation: animation),
        ),
      );

enum _Part { library, history, sources, settings }

class _RestoreForm extends HookWidget {
  const _RestoreForm({required this.info, this.dialog});

  final proto.BackupInfo info;

  /// Null in a sheet.
  final ({FDialogStyleDelta style, Animation<double> animation})? dialog;

  @override
  Widget build(BuildContext context) {
    final parts = useState(_Part.values.toSet());
    final replace = useState(false);
    final missing = info.missingSources;
    final groupStyle = dialog == null
        ? sheetTileStyle(context)
        : const FTileGroupStyleDelta.context();
    final made = 'settings.backup.made_on'.fill({
      'time': formatShortDate(info.madeAt.toIso8601String()),
    });

    FSelectTile<_Part> tile(_Part part, String title, String? subtitle) =>
        FSelectTile(
          value: part,
          title: Text('settings.backup.$title'.i18n),
          subtitle: subtitle == null ? null : Text(subtitle, maxLines: 2),
        );

    final form = Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 16,
      children: [
        if (dialog != null) Text(made),
        FSelectTileGroup<_Part>(
          style: groupStyle,
          control: .managed(
            initial: parts.value,
            onChange: (value) => parts.value = value,
          ),
          children: [
            tile(
              .library,
              'library',
              'settings.backup.library_count'.fill({
                'favorites': '${info.favorites}',
                'groups': '${info.groups}',
                'trackers': '${info.trackers}',
              }),
            ),
            tile(
              .history,
              'history',
              'settings.backup.history_count'.fill({'n': '${info.history}'}),
            ),
            tile(
              .sources,
              'sources',
              'settings.backup.sources_count'.fill({'n': '${info.repos}'}),
            ),
            tile(
              .settings,
              'settings',
              info.hasLogins ? 'settings.backup.settings_logins'.i18n : null,
            ),
          ],
        ),
        FTileGroup(
          style: groupStyle,
          // below the row: a tile cuts it to one line
          description: Text(
            (replace.value
                    ? 'settings.backup.replace_information'
                    : 'settings.backup.merge_information')
                .i18n,
          ),
          children: [
            SettingsToggleTile(
              isMobileLayout: true,
              title: 'settings.backup.replace',
              subtitle: null,
              value: replace.value,
              onChanged: (value) => replace.value = value,
            ),
          ],
        ),
        if (missing > 0)
          Text(
            'settings.backup.missing'.fill({'n': '$missing'}),
            style: dialog != null
                ? null
                : context.theme.typography.body.sm.copyWith(
                    color: context.theme.colors.mutedForeground,
                  ),
          ),
      ],
    );

    final onRestore = parts.value.isEmpty
        ? null
        : () => Navigator.of(context).pop((
            parts: (
              library: parts.value.contains(_Part.library),
              history: parts.value.contains(_Part.history),
              sources: parts.value.contains(_Part.sources),
              settings: parts.value.contains(_Part.settings),
            ),
            replace: replace.value,
          ));

    return switch (dialog) {
      null => WheelSheetFrame(
        title: 'settings.backup.restore_title'.i18n,
        subtitle: made,
        action: 'settings.backup.confirm'.i18n,
        destructive: replace.value,
        onAction: onRestore,
        gap: 8,
        child: form,
      ),
      (:final style, :final animation) => MiruDialog(
        style: style,
        animation: animation,
        title: Text('settings.backup.restore_title'.i18n),
        body: ConstrainedBox(
          constraints: BoxConstraints(
            // the rest: title, buttons, the dialog's own margins
            maxHeight: math.max(120, MediaQuery.sizeOf(context).height - 260),
          ),
          child: SingleChildScrollView(child: form),
        ),
        actions: [
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.i18n),
          ),
          FButton(
            variant: replace.value ? .destructive : .primary,
            onPress: onRestore,
            child: Text('settings.backup.confirm'.i18n),
          ),
        ],
      ),
    };
  }
}

/// True when the user confirms going back to [time].
Future<bool> confirmUndoRestore(BuildContext context, DateTime time) async {
  final body = Text(
    'settings.backup.undo.body'.fill({
      'time': formatShortDate(time.toIso8601String()),
    }),
  );
  final undo = DeviceUtil.isMobileLayout(context)
      ? await showBackupSheet<bool>(
          context,
          (context) => WheelSheetFrame(
            title: 'settings.backup.undo.name'.i18n,
            action: 'settings.backup.undo.confirm'.i18n,
            destructive: true,
            onAction: () => Navigator.of(context).pop(true),
            gap: 8,
            child: DefaultTextStyle.merge(
              style: context.theme.typography.body.sm.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
              child: body,
            ),
          ),
        )
      : await showMiruDialog<bool>(
          context: context,
          builder: (context, style, animation) => MiruDialog(
            style: style,
            animation: animation,
            title: Text('settings.backup.undo.name'.i18n),
            body: body,
            actions: [
              FButton(
                variant: .outline,
                onPress: () => Navigator.of(context).pop(false),
                child: Text('common.cancel'.i18n),
              ),
              FButton(
                variant: .destructive,
                onPress: () => Navigator.of(context).pop(true),
                child: Text('settings.backup.undo.confirm'.i18n),
              ),
            ],
          ),
        );
  return undo ?? false;
}
