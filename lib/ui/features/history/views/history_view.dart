import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/views/history_desktop_view.dart';
import 'package:miru_alpha/ui/features/history/views/history_mobile_view.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key, this.type});

  /// Optional type filter applied on load (e.g. `/home/history?type=media.manga`).
  final ExtensionType? type;

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  @override
  void initState() {
    super.initState();
    _applyTypeFilter();
  }

  @override
  void didUpdateWidget(covariant HistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-pushes of `/home/history?type=...` reuse this element because the
    // page key is unchanged, so `initState` will not run again.
    if (oldWidget.type != widget.type) _applyTypeFilter();
  }

  void _applyTypeFilter() {
    final type = widget.type;
    if (type != null) {
      Future.microtask(() {
        if (!mounted) return;
        if (DeviceUtil.isMobileLayout(context)) {
          ref.read(historyBrowseProvider.notifier).setType(type);
        } else {
          ref.read(homeDashboardProvider.notifier).setType(type);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DeviceUtil.deviceWidget(
      context: context,
      desktop: const HistoryDesktopView(),
      mobile: const HistoryMobileView(),
    );
  }
}
