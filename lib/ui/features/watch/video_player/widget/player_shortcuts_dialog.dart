import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/watch/player_keymap_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

String playerActionLabel(PlayerAction action) =>
    'player_keys.action.${action.name}'.i18n;

/// Every player key; press one to change it.
Future<void> showPlayerShortcutsDialog(BuildContext context) {
  final theme = context.theme;
  return showMiruDialog<void>(
    context: context,
    builder: (_, _, _) => FTheme(
      data: theme,
      child: FDialog(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        builder: (_, _) => const PlayerShortcutsEditor(),
      ),
    ),
  );
}

class PlayerShortcutsEditor extends HookConsumerWidget {
  const PlayerShortcutsEditor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FThemeData(:colors, :typography) = context.theme;
    final keys = ref.watch(playerKeymapProvider);
    final keymap = ref.read(playerKeymapProvider.notifier);
    final waiting = useState<PlayerAction?>(null);
    final moved = useState<String?>(null);

    void report(PlayerAction action, PlayerAction? loser) {
      moved.value = loser == null
          ? null
          : 'player_keys.moved'.fill({
              'key': ref.read(playerKeymapProvider)[action]!.label,
              'action': playerActionLabel(action),
              'other': playerActionLabel(loser),
            });
    }

    // before the focused button or the dialog's own Escape sees the key
    useEffect(() {
      KeyEventResult onKey(KeyEvent event) {
        final action = waiting.value;
        if (action == null) return KeyEventResult.ignored;
        if (event is! KeyDownEvent) return KeyEventResult.handled;
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          waiting.value = null;
        } else if (KeyChord.bindable(event.logicalKey)) {
          report(action, keymap.bind(action, .pressed(event.logicalKey)));
          waiting.value = null;
        }
        return KeyEventResult.handled;
      }

      FocusManager.instance.addEarlyKeyEventHandler(onKey);
      return () => FocusManager.instance.removeEarlyKeyEventHandler(onKey);
    }, const []);

    FTile row(PlayerAction action) {
      final chord = keys[action];
      final listening = waiting.value == action;
      void toggle() => waiting.value = listening ? null : action;
      return FTile(
        title: Text(playerActionLabel(action)),
        suffix: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (chord != action.preset)
              FButton.icon(
                variant: .ghost,
                size: .xs,
                semanticsLabel:
                    '${'common.reset'.i18n} ${playerActionLabel(action)}',
                onPress: () {
                  waiting.value = null;
                  report(action, keymap.reset(action));
                },
                child: const Icon(FLucideIcons.rotateCcw),
              ),
            FButton(
              variant: listening ? .primary : .outline,
              size: .xs,
              mainAxisSize: .min,
              onPress: toggle,
              child: Text(
                listening
                    ? 'player_keys.press'.i18n
                    : chord?.label ?? 'player_keys.none'.i18n,
              ),
            ),
          ],
        ),
        onPress: toggle,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 10, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'player_keys.title'.i18n,
                  style: typography.body.lg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FButton(
                variant: .ghost,
                size: .sm,
                mainAxisSize: .min,
                onPress: () {
                  waiting.value = null;
                  moved.value = null;
                  keymap.resetAll();
                },
                child: Text('player_keys.reset_all'.i18n),
              ),
              FButton.icon(
                variant: .ghost,
                size: .sm,
                semanticsLabel: 'common.close'.i18n,
                onPress: () => Navigator.of(context).pop(),
                child: const Icon(FLucideIcons.x),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
          child: Text(
            moved.value ?? 'player_keys.hint'.i18n,
            style: typography.body.xs.copyWith(
              height: 1.5,
              color: moved.value == null
                  ? colors.mutedForeground
                  : colors.foreground,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              for (final group in PlayerActionGroup.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: FTileGroup(
                    label: Text('player_keys.group.${group.name}'.i18n),
                    children: [
                      for (final action in PlayerAction.values)
                        if (action.group == group) row(action),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
