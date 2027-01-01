import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Desktop twin of [TrackerSelector]: a menu in place of the wheel, with the
/// account and the way out below the trackers.
class TrackerMenuButton extends HookWidget {
  const TrackerMenuButton({
    super.key,
    required this.trackers,
    required this.selected,
    required this.account,
    required this.onChanged,
    required this.onLogout,
  });

  final List<Tracker> trackers;
  final Tracker selected;

  /// Null while signed out or unknown.
  final DomainTrackingAccount? account;
  final ValueChanged<Tracker> onChanged;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final controller = useFPopoverController();
    final colors = context.theme.colors;
    return FPopoverMenu(
      control: .managed(controller: controller),
      menuAnchor: .topRight,
      childAnchor: .bottomRight,
      maxHeight: 420,
      menuBuilder: (_, controller, _) => [
        FItemGroup(
          children: [
            for (final tracker in trackers)
              FItem(
                selected: tracker.id == selected.id,
                prefix: tracker.logo(size: 16, color: colors.foreground),
                title: Text(tracker.name),
                suffix: tracker.id == selected.id
                    ? const Icon(FLucideIcons.check)
                    : null,
                onPress: () {
                  controller.hide();
                  onChanged(tracker);
                },
              ),
          ],
        ),
        if (account case final account?)
          FItemGroup(
            children: [
              FItem(
                prefix: const Icon(FLucideIcons.logOut),
                title: Text('tracking.logout'.i18n),
                subtitle: Text(
                  'tracking.signed_in'.i18n.fill({
                    'user': account.name,
                    'provider': selected.name,
                  }),
                ),
                onPress: () {
                  controller.hide();
                  onLogout();
                },
              ),
            ],
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: FButton(
          variant: .outline,
          size: .sm,
          mainAxisSize: .min,
          semanticsLabel: '${'tracking.pick'.i18n}, ${selected.name}',
          prefix: account?.avatar == null
              ? selected.logo(size: 16, color: colors.foreground)
              : TrackerAvatar(tracker: selected, account: account!, size: 20),
          suffix: Icon(FLucideIcons.chevronDown, color: colors.mutedForeground),
          onPress: controller.toggle,
          child: Flexible(
            child: Text(
              selected.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
