import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/watch/mobile_watch_page.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/ui/features/watch/load_entry.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

class WatchView extends HookConsumerWidget {
  const WatchView({super.key, required this.param});

  final WatchParams param;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The floating video itself: straight back to it. Anything else opened
    // to watch or read replaces it.
    final resumed = useMemoized(() {
      final floating = ref.read(watchPipProvider);
      return floating != null && floating.matches(param) ? floating : null;
    });
    useEffect(() {
      if (resumed == null) {
        final pip = ref.read(watchPipProvider.notifier);
        Future.microtask(pip.close);
      }
      return null;
    }, const []);
    if (resumed != null) {
      return MobileWatchPage(param: resumed.param, resumed: resumed);
    }

    // Nothing is fetched here: the pages below load the episode through
    // `watchSessionProvider`, which plays a finished download before asking
    // the extension.
    return DeviceUtil.deviceWidget(
      context: context,
      mobile: _WatchViewMobile(param: param),
      desktop: WatchLoadEntry(param: param),
    );
  }
}

class _WatchViewMobile extends StatelessWidget {
  const _WatchViewMobile({required this.param});

  final WatchParams param;

  @override
  Widget build(BuildContext context) {
    // Bangumi gets the portrait watch page (video viewport + detail-style
    // sections); manga / novel keep the fullscreen reader entry.
    if (param.type == ExtensionType.bangumi) {
      return MobileWatchPage(param: param);
    }
    return WatchLoadEntry(param: param);
  }
}
