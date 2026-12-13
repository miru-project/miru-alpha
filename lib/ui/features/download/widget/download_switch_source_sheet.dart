// The switch-source bottom sheet: the download's current extension and the
// other sources that can serve it, one tap away.
//
// The design's mock cycles a slot's source and answers with an undo toast
// ("Switched One Piece to HiAnime"); this sheet is that surface — the tap
// routes to the view, which owns the switch. The CORE carries no re-link
// yet (no `switch` on the download RPCs), so a slot whose backend row has
// no resolvable alternatives opens on the honest empty state rather than a
// list it cannot honour.
import 'package:forui/forui.dart';
import 'package:flutter/widgets.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<void> showSwitchSourceSheet(
  BuildContext context, {
  required String title,
  required String current,
  required List<String> options,
  required ValueChanged<String> onSwitched,
  double? mainAxisMaxRatio = 9 / 16,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    mainAxisMaxRatio: mainAxisMaxRatio,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) => _SwitchSourceSheet(
      title: title,
      current: current,
      options: options,
      onSwitched: onSwitched,
    ),
  );
}

class _SwitchSourceSheet extends StatelessWidget {
  const _SwitchSourceSheet({
    required this.title,
    required this.current,
    required this.options,
    required this.onSwitched,
  });

  final String title;
  final String current;
  final List<String> options;
  final ValueChanged<String> onSwitched;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final others = options.where((s) => s != current).toList();
    return HubSheetScaffold(
      title: 'download.switch_source'.i18n,
      subtitle: title,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: 'common.close'.i18n,
      child: HubCard(
        color: colors.background,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (others.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'download.no_other_sources'.i18n,
                  style: context.theme.typography.body.sm.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              )
            else
              for (var i = 0; i < others.length; i++) ...[
                if (i > 0) const HubHairline(),
                HubSheetOption(
                  title: others[i],
                  hint: 'download.switch_source_hint'.i18n,
                  leadingIcon: FLucideIcons.rss,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSwitched(others[i]);
                  },
                ),
              ],
          ],
        ),
      ),
    );
  }
}
