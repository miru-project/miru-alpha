import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';

/// The ways on when a video does not come. Null = not offered.
typedef WatchActions = ({
  VoidCallback? onRetry,
  ValueChanged<String>? onMirror,
});

/// What stands where the picture will be, on every layout: the
/// episode, whose source it is, and one line that slides on as it gets there, or to why it does not.
class WatchStage extends HookWidget {
  const WatchStage({
    super.key,
    required this.meta,
    required this.episode,
    required this.step,
    required this.actions,
    this.mirrors = const [],
    this.failure,
    this.onBack,
  });

  /// Leads the heading, level with it. Null where a header has the way back.
  final VoidCallback? onBack;

  WatchStage withBack(VoidCallback onBack) => WatchStage(
    key: key,
    meta: meta,
    episode: episode,
    step: step,
    actions: actions,
    mirrors: mirrors,
    failure: failure,
    onBack: onBack,
  );

  final ExtensionMeta meta;

  /// By number and name, see [episodeLineAt]. The title is on the page.
  final String episode;

  /// Running now.
  final WatchStep step;
  final WatchActions actions;
  final List<pb.ExtensionMirrorGroup> mirrors;
  final WatchFailure? failure;

  /// Seconds after which the ways round are offered.
  static const slowAfter = 8;

  /// Under this height: the upright 16:9 box.
  static const _compactHeight = 280.0;

  /// [PlayerCircleButton]'s box.
  static const _backWidth = 44.0;
  static const _headTop = 4.0;

  static const _motion = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    // a download that is gone: the stream is on its way
    final failure = this.failure?.cause == .file ? null : this.failure;
    final seconds = useState(0);
    // back to an earlier step: another try, the wait starts over
    final last = useRef(step);
    final tries = useRef(0);
    if (step.index < last.value.index) tries.value++;
    last.value = step;
    useEffect(() {
      seconds.value = 0;
      if (failure != null) return null;
      final timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => seconds.value++,
      );
      return timer.cancel;
    }, [failure == null, tries.value]);
    final slow = failure == null && seconds.value >= slowAfter;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _motion;

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < _compactHeight;
        // large text in the small box: the buttons go first
        final brief =
            compact &&
            (box.maxHeight < 200 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.15);
        final status = _Status(
          line: failure == null
              ? step == .extension
                    ? 'watch.step.extension'.i18n
                    : 'watch.step.source'.i18n
              : failure.title,
          seconds: slow ? seconds.value : null,
          failed: failure != null,
          detail: failure == null || brief ? null : _detail(failure),
          onCopy: failure == null ? null : () => _copy(failure),
          motion: motion,
        );
        final ways = failure != null || slow && mirrors.isNotEmpty
            ? _After(
                // a new one for each line it follows
                key: ValueKey(failure?.cause),
                motion: motion,
                child: Padding(
                  padding: EdgeInsets.only(top: brief ? 8 : 12),
                  child: _ways(context),
                ),
              )
            : null;
        final back = onBack;
        if (back != null) {
          return _pinned(back, status, ways, motion);
        }
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: SizedBox(
              width: 320,
              // the rest glides up as the buttons come in below
              child: AnimatedSize(
                duration: motion,
                curve: Curves.easeOutCubic,
                alignment: .topCenter,
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [
                    _heading(context, 44),
                    const SizedBox(height: 12),
                    status,
                    ?ways,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The phone's upright box: all of it in the middle of the picture; an error
  /// takes it up, and it becomes the header beside the way back.
  Widget _pinned(
    VoidCallback back,
    _Status status,
    Widget? ways,
    Duration motion,
  ) => LayoutBuilder(
    builder: (context, box) {
      // Laid out as the header and painted where it is: what comes in below
      // cannot make it jump or wrap on the way.
      const home = Offset(_headTop + _backWidth, _headTop);
      final room = box.maxWidth - home.dx - _right;
      final line = status.size(context, room);
      final width = math.min(
        room,
        math.max(line.width, _headingWidth(context, _pinnedIcon)),
      );
      final height = _backWidth + _below + line.height;
      final at = status.failed
          ? home
          : Offset(
              (box.maxWidth - width) / 2,
              math.max(_headTop, (box.maxHeight - height) / 2),
            );
      return Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(home.dx, home.dy, _right, 8),
            child: TweenAnimationBuilder(
              tween: Tween<Offset>(end: at - home),
              duration: motion * 1.5,
              curve: Curves.easeInOutCubic,
              builder: (_, offset, child) =>
                  Transform.translate(offset: offset, child: child),
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  // as high as the back button, so level with it
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _backWidth),
                    child: _heading(context, _pinnedIcon),
                  ),
                  const SizedBox(height: _below),
                  status,
                  ?ways,
                ],
              ),
            ),
          ),
          Positioned(
            left: _headTop,
            top: _headTop,
            height: _backWidth,
            child: Center(
              child: PlayerCircleButton(
                onPress: back,
                semanticLabel: 'common.back'.i18n,
                icon: const Icon(FLucideIcons.chevronLeft, size: 20),
              ),
            ),
          ),
        ],
      );
    },
  );

  static const _pinnedIcon = 36.0;
  static const _right = 16.0;
  static const _below = 8.0;

  TextStyle _titleStyle(BuildContext context) =>
      context.theme.typography.body.md.copyWith(
        color: context.theme.colors.foreground,
        fontWeight: .w600,
        height: 1.25,
      );

  TextStyle _nameStyle(BuildContext context) => context.theme.typography.body.xs
      .copyWith(color: context.theme.colors.mutedForeground);

  double _headingWidth(BuildContext context, double icon) {
    double width(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return icon +
        12 +
        math.max(
          width(episode, _titleStyle(context)),
          width(meta.name, _nameStyle(context)),
        );
  }

  Widget _heading(BuildContext context, double icon) {
    return Row(
      children: [
        ExtensionIcon(meta: meta, size: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .start,
            children: [
              Text(
                episode,
                maxLines: 1,
                overflow: .ellipsis,
                style: _titleStyle(context),
              ),
              Text(
                meta.name,
                maxLines: 1,
                overflow: .ellipsis,
                style: _nameStyle(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The error itself and where, or what the server said.
  String _detail(WatchFailure failure) => failure.host == null
      ? [failure.message, ?failure.where].join('\n')
      // the answer first: a long host is what gets cut
      : [failure.answer ?? 'watch.no_response'.i18n, failure.host].join(' · ');

  void _copy(WatchFailure failure) {
    Clipboard.setData(ClipboardData(text: failure.report(meta, episode)));
    showSimpleToast('watch.report_copied'.i18n);
  }

  Widget _ways(BuildContext context) {
    final failure = this.failure;
    final others = failure == null || failure.mirrors.isEmpty
        ? mirrors
        : failure.mirrors;
    final onMirror = others.isEmpty ? null : actions.onMirror;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (failure != null)
          if (actions.onRetry case final retry?)
            _button(context, 'common.retry', retry, variant: .primary),
        if (onMirror != null)
          WatchMirrorButton(mirrors: others, onPick: onMirror),
      ],
    );
  }
}

/// Comes in once the line above has slid into place.
class _After extends StatelessWidget {
  const _After({super.key, required this.motion, required this.child});

  final Duration motion;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: motion == Duration.zero ? 1.0 : 0.0, end: 1.0),
    duration: motion * 1.5,
    curve: const Interval(.4, 1, curve: Curves.easeOut),
    builder: (_, value, child) => Opacity(opacity: value, child: child),
    child: child,
  );
}

/// The line that moves: the next one comes up from below as the last leaves
/// over the top.
class _Status extends StatelessWidget {
  const _Status({
    required this.line,
    required this.seconds,
    required this.failed,
    required this.detail,
    required this.onCopy,
    required this.motion,
  });

  final String line;

  /// Shown once it takes long; counts without a slide.
  final int? seconds;
  final bool failed;

  /// Under [line], the icons level with the middle of both.
  final String? detail;
  final VoidCallback? onCopy;
  final Duration motion;

  String get _text => [line, if (seconds != null) '$seconds s'].join(' · ');

  static TextStyle _style(BuildContext context) =>
      context.theme.typography.body.sm.copyWith(
        height: 1.4,
        // the count must not shift the line
        fontFeatures: const [.tabularFigures()],
      );

  /// Of the line and its icon, without the detail.
  Size size(BuildContext context, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: _text, style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 2,
    )..layout(maxWidth: math.max(0, maxWidth - _icon - _gap));
    final size = Size(painter.width + _icon + _gap, painter.height);
    painter.dispose();
    return size;
  }

  static const _icon = 16.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final FThemeData(:colors, :typography) = context.theme;
    final current = ValueKey(line);
    // the same tree with and without an error, or the line could not slide
    return FTappable(
      onPress: onCopy,
      semanticsLabel: onCopy == null ? null : 'watch.copy_report'.i18n,
      child: Semantics(
        liveRegion: true,
        child: Row(
          mainAxisSize: .min,
          spacing: _gap,
          children: [
            SizedBox.square(
              dimension: _icon,
              child: failed
                  ? Icon(
                      FLucideIcons.circleAlert,
                      size: 16,
                      color: colors.destructive,
                    )
                  : const FCircularProgress(size: .sm),
            ),
            Flexible(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  ClipRect(
                    child: AnimatedSwitcher(
                      duration: motion,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (child, leaving) => Stack(
                        alignment: .topLeft,
                        children: [...leaving, ?child],
                      ),
                      transitionBuilder: (child, animation) => SlideTransition(
                        position: Tween(
                          begin: Offset(0, child.key == current ? 1 : -1),
                          end: Offset.zero,
                        ).animate(animation),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Text(
                        _text,
                        key: current,
                        maxLines: 2,
                        overflow: .ellipsis,
                        style: _style(context).copyWith(
                          color: failed
                              ? colors.foreground
                              : colors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
                  // opens up: the icon glides to the middle of both
                  AnimatedSize(
                    duration: motion * 1.5,
                    curve: Curves.easeInOutCubic,
                    alignment: .topLeft,
                    child: detail == null
                        ? const SizedBox()
                        : _After(
                            motion: motion,
                            child: Text(
                              detail!,
                              maxLines: 3,
                              overflow: .ellipsis,
                              style: typography.body.xs.copyWith(
                                color: colors.mutedForeground,
                                height: 1.35,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            if (detail != null)
              _After(
                motion: motion,
                child: Icon(
                  FLucideIcons.copy,
                  size: 14,
                  color: colors.mutedForeground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

double _buttonHeight(BuildContext context) =>
    DeviceUtil.isMobileLayout(context) ? 44 : 32;

/// A finger's height on touch: forui's is 40. The label shortens before it
/// leaves a narrow box, so only in a [Wrap], which gives it a width.
Widget _button(
  BuildContext context,
  String label,
  VoidCallback onPress, {
  FButtonVariant variant = .outline,
}) => FButton(
  size: .sm,
  variant: variant,
  mainAxisSize: .min,
  style: .delta(
    contentStyle: .delta(
      constraints: BoxConstraints(minHeight: _buttonHeight(context)),
    ),
  ),
  onPress: onPress,
  child: Flexible(child: Text(label.i18n, maxLines: 1, overflow: .ellipsis)),
);

/// The other mirrors of the episode (V2), by group, picked from a menu.
class WatchMirrorButton extends HookWidget {
  const WatchMirrorButton({
    super.key,
    required this.mirrors,
    required this.onPick,
    this.builder,
  });

  /// What opens the menu; null = the stage's button.
  final Widget Function(VoidCallback toggle)? builder;

  final List<pb.ExtensionMirrorGroup> mirrors;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final controller = useFPopoverController();
    return FPopoverMenu.tiles(
      control: .managed(controller: controller),
      maxHeight: 320,
      menu: [
        for (final group in mirrors)
          .group(
            children: [
              for (final mirror in group.mirrors)
                FTile(
                  title: Text(
                    // "720p" alone says little: whose. The popover draws no
                    // group labels.
                    [
                      if (mirrors.length > 1 && group.title.isNotEmpty)
                        group.title,
                      mirror.name.isEmpty ? mirror.url : mirror.name,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  onPress: () {
                    controller.hide();
                    onPick(mirror.url);
                  },
                ),
            ],
          ),
      ],
      child:
          builder?.call(controller.toggle) ??
          _button(context, 'watch.switch_mirror', controller.toggle),
    );
  }
}
