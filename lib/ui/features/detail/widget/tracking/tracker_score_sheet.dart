import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';

/// Score editor sheet: a 0–10 stepper in half points.
class TrackerScoreSheet extends StatefulWidget {
  const TrackerScoreSheet({
    super.key,
    required this.initial,
    required this.themeData,
  });

  final double initial;
  final FThemeData themeData;

  @override
  State<TrackerScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState extends State<TrackerScoreSheet> {
  late double _value = widget.initial;

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: widget.themeData,
      child: HubSheetScaffold(
        title: 'tracking.anilist.score'.i18n,
        subtitle: null,
        onClose: () => Navigator.of(context).pop(),
        footer: FButton(
          onPress: () => Navigator.of(context).pop(_value),
          child: Text('common.save'.i18n),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _step(-0.5, FLucideIcons.minus, 'tracking.score_less'.i18n),
            SizedBox(
              width: 112,
              child: Text(
                trackerScoreText(_value),
                textAlign: TextAlign.center,
                style: context.theme.typography.body.xl.copyWith(
                  color: context.theme.colors.foreground,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _step(0.5, FLucideIcons.plus, 'tracking.score_more'.i18n),
          ],
        ),
      ),
    );
  }

  Widget _step(double by, IconData icon, String label) => SizedBox.square(
    dimension: 44,
    child: FButton.icon(
      variant: .outline,
      semanticsLabel: label,
      onPress: () {
        context.theme.hapticFeedback.selectionClick();
        setState(() => _value = (_value + by).clamp(0, 10));
      },
      child: Icon(icon, size: 18),
    ),
  );
}
