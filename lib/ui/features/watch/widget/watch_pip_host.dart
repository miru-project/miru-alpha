import 'dart:async';
import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Sits above the router: the floating video stays put while pages change.
class WatchPipHost extends ConsumerWidget {
  const WatchPipHost({
    super.key,
    required this.child,
    required this.onOpen,
    this.surface,
  });

  final Widget child;

  /// Opens the watch page of the floating video.
  final ValueChanged<WatchParams> onOpen;

  /// Stands in for the engine's picture (tests).
  @visibleForTesting
  final Widget? surface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(watchPipProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (session != null)
          PlayerTheme(
            key: ObjectKey(session.vidPr),
            child: _PipWindow(
              session: session,
              onOpen: () => onOpen(session.param),
              surface: surface,
            ),
          ),
      ],
    );
  }
}

class _PipWindow extends ConsumerStatefulWidget {
  const _PipWindow({required this.session, required this.onOpen, this.surface});

  final WatchPipSession session;
  final VoidCallback onOpen;
  final Widget? surface;

  @override
  ConsumerState<_PipWindow> createState() => _PipWindowState();
}

class _PipWindowState extends ConsumerState<_PipWindow> {
  static const _move = Duration(milliseconds: 320);
  static const _edge = 12.0;

  /// Clear of a page's header and of the tab bar.
  static const _header = 60.0, _tabs = 76.0;

  /// Starts on the page's canvas, then glides to its corner.
  bool _landed = false;
  bool _opening = false;
  bool _dismissed = false;
  Alignment _corner = Alignment.bottomRight;

  /// Its part of the screen's width; pinched, it keeps the size.
  double _part = .56;
  double _pinchedFrom = .56;

  /// The window's place under the finger; null at rest.
  Rect? _held;
  Timer? _out;

  WatchPip get _pip => ref.read(watchPipProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _landed = true);
    });
  }

  @override
  void didUpdateWidget(_PipWindow old) {
    super.didUpdateWidget(old);
    final phase = widget.session.phase;
    if (phase == old.session.phase) return;
    switch (phase) {
      case WatchPipPhase.pulled:
        _out?.cancel();
      case WatchPipPhase.floating:
        _opening = false;
        // let go: down to the side it was pulled to
        if (_pip.pull.value case final pull?) {
          final left = pull.to.dx < MediaQuery.sizeOf(context).width / 2;
          _corner = left ? Alignment.bottomLeft : Alignment.bottomRight;
        }
      case WatchPipPhase.returning:
        _held = null;
        _out?.cancel();
        _out = Timer(_move, _pip.finish);
    }
  }

  @override
  void dispose() {
    _out?.cancel();
    super.dispose();
  }

  void _open() {
    // one tap, one page
    if (_opening) return;
    _opening = true;
    widget.onOpen();
  }

  void _close() {
    WakelockPlus.disable();
    _pip.close();
  }

  /// Falls off the screen's end, then closes.
  void _dismiss() {
    setState(() {
      _held = null;
      _dismissed = true;
    });
    _out?.cancel();
    _out = Timer(_move, _close);
  }

  /// The picture under the finger that pulls it off the page: from the whole
  /// canvas to the window's size, held at the same spot all the way.
  Rect _pulled(WatchPipPull pull, Rect canvas, Size window, double height) {
    final box = context.findRenderObject() as RenderBox?;
    Offset local(Offset p) => box?.globalToLocal(p) ?? p;
    final from = local(pull.from), to = local(pull.to);
    final part = Curves.easeOut.transform(
      ((to.dy - from.dy) / (height * .4)).clamp(0.0, 1.0),
    );
    final size = Size.lerp(canvas.size, window, part)!;
    final grip = from - canvas.topLeft;
    return (to -
            Offset(
              grip.dx / canvas.width * size.width,
              grip.dy / canvas.height * size.height,
            )) &
        size;
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.session.phase;
    final vidPr = widget.session.vidPr;
    // keeps the episode, and with it the history row, of the page
    ref.watch(widget.session.epPr);
    ref.listen(vidPr.select((s) => s.isPlaying), (_, playing) {
      if (_pip.active) WakelockPlus.toggle(enable: playing);
    });
    final (streamRatio, _) = ref.watch(
      vidPr.select((s) => (s.ratio, s.playbackEpoch)),
    );
    final ratio = streamRatio == 0 ? 16 / 9 : streamRatio;
    final media = MediaQuery.of(context);
    final still = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, box) {
        final screen = box.biggest;
        final canvas = Rect.fromLTWH(
          0,
          media.padding.top,
          screen.width,
          math.min(screen.width * 9 / 16, screen.height * .72),
        );
        Size sized(double part) {
          final width = (screen.width * part).clamp(
            180.0,
            math.min<double>(screen.width - 2 * _edge, 480),
          );
          return Size(width, width / ratio.clamp(1.0, 2.4));
        }

        final size = sized(_part);
        final room = Rect.fromLTRB(
          _edge,
          media.padding.top + _header,
          screen.width - _edge,
          screen.height -
              math.max(
                media.padding.bottom + _tabs,
                media.viewInsets.bottom + _edge,
              ),
        );
        final rest = _corner.inscribe(size, room);
        final onPage = !_landed || phase == WatchPipPhase.returning;
        final floating = phase == WatchPipPhase.floating && !onPage;
        final radius = onPage
            ? BorderRadius.zero
            : context.theme.style.borderRadius.lg;

        void release(Offset velocity) {
          final held = _held;
          if (held == null) return;
          // down off the bottom row: thrown away
          final low = held.center.dy - rest.center.dy;
          if (_corner.y > 0 &&
              (low > size.height * .4 || (low > 0 && velocity.dy > 700))) {
            return _dismiss();
          }
          final aim = held.center + velocity * .15;
          setState(() {
            _held = null;
            _corner = Alignment(
              aim.dx < screen.width / 2 ? -1 : 1,
              aim.dy < screen.height / 2 ? -1 : 1,
            );
          });
        }

        final window = IgnorePointer(
          ignoring: !floating || _dismissed,
          child: Semantics(
            label: 'watch.pip_open'.i18n,
            button: true,
            child: GestureDetector(
              onTap: _open,
              // one finger moves it, two size it
              onScaleStart: (_) => setState(() {
                _held = rest;
                _pinchedFrom = _part;
              }),
              onScaleUpdate: (d) => setState(() {
                final held = _held;
                if (held == null) return;
                if (d.pointerCount > 1) {
                  _part = (_pinchedFrom * d.scale).clamp(.45, .94);
                }
                final now = sized(_part);
                _held = Rect.fromCenter(
                  center: held.center + d.focalPointDelta,
                  width: now.width,
                  height: now.height,
                );
              }),
              onScaleEnd: (d) => release(d.velocity.pixelsPerSecond),
              child: AnimatedContainer(
                duration: _move,
                curve: Curves.easeOutCubic,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: radius,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 20,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: Color(onPage ? 0x00FFFFFF : 0x33FFFFFF),
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: ratio,
                        child:
                            widget.surface ??
                            VideoPlayer(ref.read(vidPr.notifier).vidController),
                      ),
                    ),
                    AnimatedOpacity(
                      opacity: floating ? 1 : 0,
                      duration: _move,
                      child: _PipControls(vidPr: vidPr, onClose: _close),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        return ValueListenableBuilder(
          valueListenable: _pip.pull,
          child: window,
          builder: (context, pull, window) {
            final under = phase == WatchPipPhase.pulled && pull != null
                ? _pulled(pull, canvas, size, screen.height)
                : _held;
            return Stack(
              children: [
                AnimatedPositioned.fromRect(
                  rect:
                      under ??
                      (onPage
                          ? canvas
                          : _dismissed
                          ? rest.shift(Offset(0, screen.height - rest.top + 24))
                          : rest),
                  duration: under != null || still ? Duration.zero : _move,
                  curve: Curves.easeOutCubic,
                  child: window!,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Close and play / pause in opposite corners, the middle opens the page.
class _PipControls extends ConsumerWidget {
  const _PipControls({required this.vidPr, required this.onClose});

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(vidPr.select((s) => s.isPlaying));
    final failed = ref.watch(vidPr.select((s) => s.playerError != null));
    final part = ref.watch(
      vidPr.select((s) {
        final total = s.duration.inMilliseconds;
        return total <= 0
            ? 0.0
            : (s.position.inMilliseconds / total).clamp(0.0, 1.0);
      }),
    );
    final playOrPause = ref.read(vidPr.notifier).playOrPause;
    return Stack(
      fit: StackFit.expand,
      children: [
        // the page tells what went wrong
        if (failed)
          const Center(
            child: Icon(
              FLucideIcons.triangleAlert,
              size: 24,
              color: Colors.white,
            ),
          ),
        Align(
          alignment: Alignment.topRight,
          child: _PipTarget(
            onTap: onClose,
            child: Semantics(
              label: 'common.close'.i18n,
              button: true,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: kPlayerDisc,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 32,
                  child: Icon(FLucideIcons.x, size: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        if (!failed)
          Align(
            alignment: Alignment.bottomLeft,
            child: _PipTarget(
              onTap: playOrPause,
              child: PlayerPlayPauseDisc(
                isPlaying: playing,
                onPress: playOrPause,
                box: 32,
                iconSize: 16,
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomLeft,
          child: FractionallySizedBox(
            widthFactor: part,
            child: SizedBox(
              height: 3,
              child: ColoredBox(color: context.theme.colors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

/// A 32 disc in a finger's 48.
class _PipTarget extends StatelessWidget {
  const _PipTarget({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: onTap,
    child: SizedBox.square(dimension: 48, child: Center(child: child)),
  );
}
