/// Skip feedback over a picture. Tap to skip; quick taps add up.
library;

import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

/// The skip feedback, both directions.
List<WidgetbookComponent> buildPlayerSeekBurstComponents() => [
  WidgetbookComponent(
    name: 'PlayerSeekBurst',
    useCases: [
      WidgetbookUseCase(
        name: 'Forward (tap, tap again to add)',
        builder: (context) => catalogFrame(_BurstHost(forward: true)),
      ),
      WidgetbookUseCase(
        name: 'Rewind (tap, tap again to add)',
        builder: (context) => catalogFrame(_BurstHost(forward: false)),
      ),
    ],
  ),
];

class _BurstHost extends StatefulWidget {
  const _BurstHost({required this.forward});

  final bool forward;

  @override
  State<_BurstHost> createState() => _BurstHostState();
}

class _BurstHostState extends State<_BurstHost> {
  late SeekBurst? _burst = SeekBurst(forward: widget.forward, seconds: 10);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => setState(
      () => _burst = SeekBurst.after(_burst, forward: widget.forward, step: 10),
    ),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            'https://picsum.photos/id/1039/1280/720',
            fit: BoxFit.cover,
          ),
          if (_burst case final burst?)
            PlayerSeekBurst(
              burst: burst,
              onDone: () => setState(() => _burst = null),
            ),
        ],
      ),
    ),
  );
}
