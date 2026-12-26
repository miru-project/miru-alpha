import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/features/setting/views/desktop_settings_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Desktop settings (user directive 2026-11-12): a dialog over the page, not
/// a route; opened by the header gear, or at a [section].
Future<void> showSettingsDialog(
  BuildContext context, {
  SideBarName section = .general,
}) => showMiruDialog(
  context: context,
  builder: (_, _, _) => Consumer(
    // live theme: the route captured the one it was opened with
    builder: (context, ref, _) => FTheme(
      data: ref.watch(applicationControllerProvider.select((s) => s.themeData)),
      child: FDialog(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 720),
        builder: (_, _) => _SettingsDialogBody(section: section),
      ),
    ),
  ),
);

class _SettingsDialogBody extends HookWidget {
  const _SettingsDialogBody({required this.section});

  final SideBarName section;

  @override
  Widget build(BuildContext context) {
    final selected = useState(section);
    return SizedBox(
      width: 940,
      height: 680,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the dialog's only chrome
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                Text(
                  'common.settings'.i18n,
                  style: context.theme.typography.body.lg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                FButton.icon(
                  variant: .ghost,
                  size: .sm,
                  semanticsLabel: 'common.close'.i18n,
                  onPress: () => Navigator.of(context).pop(),
                  child: const Icon(FLucideIcons.x, size: 18),
                ),
              ],
            ),
          ),
          FDivider(
            style: FDividerStyleDelta.delta(
              padding: EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
            ),
          ),
          Expanded(
            child: DesktopSettingsView(
              selected: selected.value,
              onSelect: (name) => selected.value = name,
            ),
          ),
        ],
      ),
    );
  }
}
