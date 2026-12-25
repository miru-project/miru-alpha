import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The small button at the end of a service's row: icon, then what it does.
class TrackerRowButton extends StatelessWidget {
  const TrackerRowButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPress,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => FButton(
    variant: .outline,
    size: .sm,
    mainAxisSize: .min,
    onPress: onPress,
    prefix: Icon(icon),
    child: Text(label),
  );
}

/// Signs in to [tracker], or leads to where its key is entered. While the
/// browser is open it takes the sign-in back.
class TrackerLoginButton extends ConsumerWidget {
  const TrackerLoginButton(this.tracker, {super.key});

  final Tracker tracker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final login = ref.read(trackingLoginProvider.notifier);
    if (ref.watch(trackingLoginProvider) == tracker.id) {
      return TrackerRowButton(
        icon: FLucideIcons.x,
        label: 'common.cancel'.i18n,
        onPress: login.cancel,
      );
    }
    return tracker.ready
        ? TrackerRowButton(
            icon: FLucideIcons.logIn,
            label: 'tracking.login'.i18n,
            onPress: () => login.start(tracker),
          )
        : TrackerRowButton(
            icon: FLucideIcons.keyRound,
            label: 'tracking.add_key'.i18n,
            onPress: () => context.push('/settings/general'),
          );
  }
}

/// Opens the title's page at the service.
class TrackerSiteButton extends ConsumerWidget {
  const TrackerSiteButton({super.key, required this.site, required this.page});

  final String site;
  final Uri page;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox.square(
    dimension: 44,
    child: FButton.icon(
      variant: .ghost,
      semanticsLabel: 'tracking.open_site'.fill({'site': site}),
      onPress: () async {
        try {
          if (await ref.read(trackingBrowserProvider)(page)) return;
        } catch (_) {
          // Said below.
        }
        showSimpleToast('common.error'.i18n);
      },
      child: const Icon(FLucideIcons.externalLink, size: 18),
    ),
  );
}
