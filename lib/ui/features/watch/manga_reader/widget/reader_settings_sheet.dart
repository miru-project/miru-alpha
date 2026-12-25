import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/provider/watch/screen_brightness_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_sheet.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_segmented.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Opens the reader display settings as a FORUI modal sheet and resolves once
/// it is dismissed.
Future<void> showReaderSettingsSheet(
  BuildContext context, {
  required MangaReaderProvider mangaProvider,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    mainAxisMaxRatio: 0.85,
    builder: (context) => _SettingsSheet(mangaProvider: mangaProvider),
  );
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet({required this.mangaProvider});

  final MangaReaderProvider mangaProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mangaProvider);
    final reader = ref.read(mangaProvider.notifier);
    final continuous = state.readMode == MangaReadMode.webToon;
    return ReaderSheetPanel(
      maxHeightFactor: 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReaderSheetHandle(onPress: () => Navigator.of(context).maybePop()),
          _SheetHeader(
            title: 'reader.manga.settings'.i18n,
            onReset: reader.resetDisplaySettings,
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionLabel('reader.manga.read_mode.name'.i18n),
                  const SizedBox(height: 8),
                  ReaderSegmented<MangaReadMode>(
                    value: state.readMode,
                    options: MangaReadMode.values,
                    onChanged: reader.changeReadMode,
                    expand: true,
                    labelBuilder: (mode) =>
                        'reader.manga.read_mode.${mode.name}'.i18n,
                  ),
                  const SizedBox(height: 24),
                  _BrightnessSection(state: state, reader: reader),
                  const SizedBox(height: 24),
                  _SectionLabel('reader.manga.canvas_background'.i18n),
                  const SizedBox(height: 8),
                  ReaderSegmented<MangaCanvasBackground>(
                    value: state.canvasBackground,
                    options: MangaCanvasBackground.values,
                    onChanged: reader.setCanvasBackground,
                    expand: true,
                    labelBuilder: (background) =>
                        'reader.manga.canvas_options.${background.name}'.i18n,
                  ),
                  const SizedBox(height: 24),
                  _SectionLabel(
                    'reader.manga.page_gap'.i18n,
                    value: '${state.pageGap}px',
                  ),
                  const SizedBox(height: 8),
                  _IntSlider(
                    label: 'reader.manga.page_gap'.i18n,
                    unit: 'px',
                    tickEvery: 8,
                    min: kMangaPageGapMin,
                    max: kMangaPageGapMax,
                    value: state.pageGap,
                    onChanged: reader.setPageGap,
                  ),
                  const SizedBox(height: 24),
                  FTileGroup(
                    children: [
                      // no edge zones in the strip; disabled, not hidden, so
                      // the sheet keeps its height under the finger
                      _toggleTile(
                        context,
                        title: 'reader.manga.tap_to_turn_page.name'.i18n,
                        description: continuous
                            ? 'reader.manga.tap_to_turn_page.unavailable'.i18n
                            : 'reader.manga.tap_to_turn_page.hint'.i18n,
                        value: state.tapToTurnPage,
                        enabled: !continuous,
                        onChange: reader.setTapToTurnPage,
                      ),
                      _toggleTile(
                        context,
                        title: 'reader.manga.keep_screen_on.name'.i18n,
                        description: 'reader.manga.keep_screen_on.hint'.i18n,
                        value: state.keepScreenOn,
                        onChange: reader.setKeepScreenOn,
                      ),
                      _toggleTile(
                        context,
                        title: 'reader.manga.invert_colors.name'.i18n,
                        description: 'reader.manga.invert_colors.hint'.i18n,
                        value: state.invertColors,
                        onChange: reader.setInvertColors,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Always the brightness the screen has: the phone's own in auto, followed
/// live, and where manual starts from.
class _BrightnessSection extends ConsumerWidget {
  const _BrightnessSection({required this.state, required this.reader});

  final MangaReaderState state;
  final MangaReader reader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auto = state.brightnessMode == MangaBrightnessMode.auto;
    final system = ref.watch(systemBrightnessProvider).value;
    final shown = auto ? system : state.brightness;
    return Column(
      children: [
        _SectionLabel(
          'reader.manga.brightness'.i18n,
          value: shown == null ? null : '$shown%',
        ),
        const SizedBox(height: 8),
        ReaderSegmented<MangaBrightnessMode>(
          value: state.brightnessMode,
          options: MangaBrightnessMode.values,
          onChanged: (mode) => auto && mode == .manual && system != null
              ? reader.setBrightness(system)
              : reader.setBrightnessMode(mode),
          expand: true,
          labelBuilder: (mode) =>
              'reader.manga.brightness_options.${mode.name}'.i18n,
        ),
        const SizedBox(height: 8),
        // live in auto too: moving it takes the screen over
        _IntSlider(
          label: 'reader.manga.brightness'.i18n,
          unit: '%',
          tickEvery: 20,
          min: kMangaBrightnessMin,
          max: kMangaBrightnessMax,
          value: shown ?? state.brightness,
          onChanged: reader.setBrightness,
        ),
      ],
    );
  }
}

/// Section title, with the section's current value at the row's end.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.value});

  final String text;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.typography.body.sm.copyWith(
      fontWeight: FontWeight.w600,
      color: context.theme.colors.foreground,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (value case final value?) Text(value, style: style),
      ],
    );
  }
}

class _IntSlider extends StatelessWidget {
  const _IntSlider({
    required this.label,
    required this.unit,
    required this.tickEvery,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String unit;

  /// Labelled tick each this many units, from [min].
  final int tickEvery;
  final int min;
  final int max;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final span = max - min;
    String format(double fraction) => '${min + (fraction * span).round()}$unit';
    return FSlider(
      // Lifted, not managed: a managed control only reads `initial` once,
      // so a slider rebuilt with a new value would keep the old thumb.
      control: FSliderControl.liftedContinuous(
        value: FSliderValue(max: (value - min) / span),
        stepPercentage: 1 / span,
        onChange: (next) => onChanged(min + (next.max * span).round()),
      ),
      marks: [
        for (var at = min; at <= max; at += tickEvery)
          FSliderMark(value: (at - min) / span, label: Text('$at')),
      ],
      tooltipBuilder: (_, fraction) => Text(format(fraction)),
      semanticFormatterCallback: (next) => '$label ${format(next.max)}',
      semanticValueFormatterCallback: format,
    );
  }
}

/// The whole row toggles; the switch only shows the state.
FTile _toggleTile(
  BuildContext context, {
  required String title,
  required String description,
  required bool value,
  required ValueChanged<bool> onChange,
  bool enabled = true,
}) => FTile(
  enabled: enabled,
  title: Text(title, maxLines: 2),
  subtitle: Text(description, maxLines: 2),
  suffix: IgnorePointer(
    child: FSwitch(value: value, enabled: enabled, onChange: (_) {}),
  ),
  onPress: () {
    context.theme.hapticFeedback.selectionClick();
    onChange(!value);
  },
);

/// Title + reset. No close or confirm button: changes apply live, the grabber
/// or the barrier dismisses.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onReset});

  final String title;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
                color: context.theme.colors.foreground,
              ),
            ),
          ),
          FButton(
            variant: .ghost,
            size: .sm,
            mainAxisSize: .min,
            onPress: onReset,
            child: Text('reader.manga.apply_defaults'.i18n),
          ),
        ],
      ),
    );
  }
}
