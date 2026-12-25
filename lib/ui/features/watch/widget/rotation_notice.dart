import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

enum RotationChange { on, off, turned }

/// Something auto rotation just did. Compared by identity: the same change
/// twice is told twice.
class RotationNotice {
  RotationNotice(this.change);

  final RotationChange change;

  static const stay = Duration(milliseconds: 1800);
}

/// Says it on the picture: in the title's place upright, under the header in
/// landscape.
class RotationNoticeHud extends StatelessWidget {
  const RotationNoticeHud({
    super.key,
    required this.notice,
    required this.landscape,
  });

  final RotationNotice? notice;
  final bool landscape;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          // upright: between the header's buttons
          padding: landscape
              ? const EdgeInsets.only(top: 68)
              : const EdgeInsets.fromLTRB(96, 6, 96, 0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: switch (notice) {
              null => const SizedBox.shrink(),
              final n => Semantics(
                key: ObjectKey(n),
                liveRegion: true,
                child: SizedBox(
                  height: 40,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PlayerHud(
                      icon: Icon(switch (n.change) {
                        RotationChange.off => FLucideIcons.smartphone,
                        _ => FLucideIcons.rotateCwSquare,
                      }),
                      label: switch (n.change) {
                        RotationChange.on => 'watch.auto_rotation_on',
                        RotationChange.off => 'watch.auto_rotation_off',
                        RotationChange.turned => 'watch.auto_rotated',
                      }.i18n,
                    ),
                  ),
                ),
              ),
            },
          ),
        ),
      ),
    ),
  );
}
