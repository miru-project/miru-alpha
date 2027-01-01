import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/features/setting/settings_dialog.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_actions.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// No account to show: still asking, couldn't ask, no key, waiting for the
/// browser, or simply not signed in.
class TrackingSignedOut extends HookConsumerWidget {
  const TrackingSignedOut({super.key, required this.filter});

  final TrackingFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A key added in Settings unlocks its sign-in.
    useListenable(MiruSettings.revision);
    final tracker = filter.tracker;
    final account = ref.watch(trackerAccountProvider(tracker.id));
    final login = ref.read(trackingLoginProvider.notifier);
    final name = {'provider': tracker.name};
    if (ref.watch(trackingLoginProvider) == tracker.id) {
      return TrackingBlock(
        title: 'tracking.waiting'.i18n.fill(name),
        hint: 'tracking.waiting_hint'.i18n,
        action: 'tracking.open_again'.i18n,
        onAction: () => login.start(tracker),
        secondary: 'common.cancel'.i18n,
        onSecondary: login.cancel,
      );
    }
    if (account.isLoading) {
      return const SliverFillRemaining(child: LoadingState());
    }
    if (account.hasError) {
      return TrackingBlock(
        icon: FLucideIcons.cloudOff,
        title: 'tracking.load_failed'.i18n,
        hint: 'tracking.load_failed_hint'.i18n,
        action: 'common.retry'.i18n,
        onAction: () => reloadTracking(ref, filter),
      );
    }
    if (!tracker.ready) {
      return TrackingBlock(
        icon: FLucideIcons.keyRound,
        title: 'tracking.key_title'.i18n.fill(name),
        hint: 'tracking.key_hint'.i18n,
        action: 'tracking.key_action'.i18n,
        onAction: () => DeviceUtil.isMobileLayout(context)
            ? context.push('/settings/general')
            : showSettingsDialog(context),
      );
    }
    return TrackingBlock(
      icon: FLucideIcons.clipboardClock,
      title: 'tracking.connect_title'.i18n.fill(name),
      hint: 'tracking.connect_hint'.i18n.fill(name),
      action: 'tracking.login_to'.i18n.fill(name),
      onAction: () => login.start(tracker),
    );
  }
}

/// What stands in for the lists: loading, failed, none yet, none that match.
/// Null = there are titles to show.
Widget? trackingStandIn({
  required TrackingFilter filter,
  required AsyncValue<TrackingLists> library,
  required TrackingBrowseResult result,
  required VoidCallback onRetry,
  required VoidCallback onClear,
}) {
  if (library.value == null) {
    return library.hasError
        ? TrackingBlock(
            icon: FLucideIcons.cloudOff,
            title: 'tracking.load_failed'.i18n,
            hint: 'tracking.load_failed_hint'.i18n,
            action: 'common.retry'.i18n,
            onAction: onRetry,
          )
        : const SliverFillRemaining(child: LoadingState());
  }
  if (result.counts.isEmpty) {
    return TrackingBlock(
      icon: FLucideIcons.clipboardClock,
      title: 'tracking.empty'.i18n,
      hint: 'tracking.empty_hint'.i18n.fill({'provider': filter.tracker.name}),
    );
  }
  if (result.sections.isEmpty) {
    return TrackingBlock(
      icon: FLucideIcons.searchX,
      title: 'common.no_results'.i18n,
      action: 'favorite.clear_filters'.i18n,
      onAction: onClear,
    );
  }
  return null;
}
