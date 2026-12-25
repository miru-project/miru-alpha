import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/watch/view_models/watch_view_model.dart';
import 'package:miru_alpha/ui/features/watch/mobile_watch_page.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/core/error_state.dart';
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

    final viewModelAsync = ref.watch(
      watchViewModelProvider(param.meta.packageName, param.detailUrl),
    );
    final notifier = ref.read(
      watchViewModelProvider(param.meta.packageName, param.detailUrl).notifier,
    );

    return viewModelAsync.when(
      loading: () => const LoadingState(),
      error: (error, stack) => ErrorState(
        message: 'watch.load_failed'.i18n,
        child: Text(error.toString(), textAlign: TextAlign.center),
      ),
      data: (state) {
        return DeviceUtil.deviceWidget(
          context: context,
          mobile: _WatchViewMobile(param: param, notifier: notifier),
          desktop: _WatchViewDesktop(param: param, notifier: notifier),
        );
      },
    );
  }
}

class _WatchViewMobile extends HookConsumerWidget {
  const _WatchViewMobile({required this.param, required this.notifier});

  final WatchParams param;
  final WatchViewModel notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bangumi gets the portrait watch page (video viewport + detail-style
    // sections); manga / novel keep the fullscreen reader entry.
    if (param.type == ExtensionType.bangumi) {
      return MobileWatchPage(param: param);
    }
    return WatchLoadEntry(param: param);
  }
}

class _WatchViewDesktop extends HookConsumerWidget {
  const _WatchViewDesktop({required this.param, required this.notifier});

  final WatchParams param;
  final WatchViewModel notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return WatchLoadEntry(param: param);
  }
}
