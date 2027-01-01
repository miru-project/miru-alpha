import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_desktop_view.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_mobile_view.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

class TrackingView extends StatelessWidget {
  const TrackingView({super.key});

  @override
  Widget build(BuildContext context) => DeviceUtil.deviceWidget(
    context: context,
    desktop: const TrackingDesktopView(),
    mobile: const TrackingMobileView(),
  );
}
