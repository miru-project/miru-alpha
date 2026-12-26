import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// One key with its modifiers.
class KeyChord {
  const KeyChord(
    this.key, {
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
    this.meta = false,
  });

  /// [key] with the modifiers held right now.
  factory KeyChord.pressed(LogicalKeyboardKey key) {
    final board = HardwareKeyboard.instance;
    return KeyChord(
      key,
      ctrl: board.isControlPressed,
      shift: board.isShiftPressed,
      alt: board.isAltPressed,
      meta: board.isMetaPressed,
    );
  }

  final LogicalKeyboardKey key;
  final bool ctrl;
  final bool shift;
  final bool alt;
  final bool meta;

  /// Stored form: `ctrl+shift+32`, the number being the key id.
  String get id => [
    if (ctrl) 'ctrl',
    if (shift) 'shift',
    if (alt) 'alt',
    if (meta) 'meta',
    '${key.keyId}',
  ].join('+');

  static KeyChord? fromId(String id) {
    final parts = id.split('+');
    final keyId = int.tryParse(parts.last);
    if (keyId == null) return null;
    return KeyChord(
      LogicalKeyboardKey.findKeyByKeyId(keyId) ?? LogicalKeyboardKey(keyId),
      ctrl: parts.contains('ctrl'),
      shift: parts.contains('shift'),
      alt: parts.contains('alt'),
      meta: parts.contains('meta'),
    );
  }

  /// "Shift + →"
  String get label => [
    if (ctrl) 'Ctrl',
    if (shift) 'Shift',
    if (alt) 'Alt',
    if (meta) 'Meta',
    _names[key] ??
        (key.keyLabel.isEmpty
            ? '#${key.keyId.toRadixString(16)}'
            : key.keyLabel),
  ].join(' + ');

  static final _names = {
    LogicalKeyboardKey.space: 'Space',
    LogicalKeyboardKey.arrowLeft: '←',
    LogicalKeyboardKey.arrowRight: '→',
    LogicalKeyboardKey.arrowUp: '↑',
    LogicalKeyboardKey.arrowDown: '↓',
  };

  /// Can't stand alone, or already has a fixed job (Escape: back out).
  static bool bindable(LogicalKeyboardKey key) => !_unbindable.contains(key);

  static final _unbindable = {
    LogicalKeyboardKey.escape,
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.controlRight,
    LogicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.altLeft,
    LogicalKeyboardKey.altRight,
    LogicalKeyboardKey.altGraph,
    LogicalKeyboardKey.metaLeft,
    LogicalKeyboardKey.metaRight,
    LogicalKeyboardKey.capsLock,
    LogicalKeyboardKey.fn,
  };

  @override
  bool operator ==(Object other) => other is KeyChord && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum PlayerActionGroup { playback, sound, view }

/// What a key can do in the desktop player. Names are stored: don't rename.
enum PlayerAction {
  playPause(.playback, KeyChord(LogicalKeyboardKey.space)),
  seekBack(.playback, KeyChord(LogicalKeyboardKey.arrowLeft), repeats: true),
  seekForward(
    .playback,
    KeyChord(LogicalKeyboardKey.arrowRight),
    repeats: true,
  ),
  jumpBack(
    .playback,
    KeyChord(LogicalKeyboardKey.arrowLeft, shift: true),
    repeats: true,
  ),
  jumpForward(
    .playback,
    KeyChord(LogicalKeyboardKey.arrowRight, shift: true),
    repeats: true,
  ),
  previousEpisode(.playback, KeyChord(LogicalKeyboardKey.keyP)),
  nextEpisode(.playback, KeyChord(LogicalKeyboardKey.keyN)),
  speedDown(.playback, KeyChord(LogicalKeyboardKey.bracketLeft)),
  speedUp(.playback, KeyChord(LogicalKeyboardKey.bracketRight)),
  speedReset(.playback, KeyChord(LogicalKeyboardKey.backspace)),
  volumeUp(.sound, KeyChord(LogicalKeyboardKey.arrowUp), repeats: true),
  volumeDown(.sound, KeyChord(LogicalKeyboardKey.arrowDown), repeats: true),
  mute(.sound, KeyChord(LogicalKeyboardKey.keyM)),
  fullscreen(.view, KeyChord(LogicalKeyboardKey.keyF)),
  fitWidth(.view, KeyChord(LogicalKeyboardKey.keyW)),
  subtitles(.view, KeyChord(LogicalKeyboardKey.keyC)),
  episodes(.view, KeyChord(LogicalKeyboardKey.keyE)),
  shortcuts(.view, KeyChord(LogicalKeyboardKey.f1));

  const PlayerAction(this.group, this.preset, {this.repeats = false});

  final PlayerActionGroup group;
  final KeyChord preset;

  /// Goes on while the key is held.
  final bool repeats;
}

final playerKeymapProvider =
    NotifierProvider<PlayerKeymap, Map<PlayerAction, KeyChord?>>(
      PlayerKeymap.new,
    );

/// The key of every action; null = none. Only changes are stored, so a new
/// default reaches everyone who left that action alone.
class PlayerKeymap extends Notifier<Map<PlayerAction, KeyChord?>> {
  @override
  Map<PlayerAction, KeyChord?> build() => _read(
    MiruSettings.getSetting<String>(SettingKey.playerShortcuts) ?? '{}',
  );

  static Map<PlayerAction, KeyChord?> _read(String raw) {
    Map<String, dynamic> stored;
    try {
      stored = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      stored = const {};
    }
    return {
      for (final action in PlayerAction.values)
        action: switch (stored[action.name]) {
          '' => null,
          final String id => KeyChord.fromId(id) ?? action.preset,
          _ => action.preset,
        },
    };
  }

  PlayerAction? actionOf(KeyChord chord) {
    for (final MapEntry(:key, :value) in state.entries) {
      if (value == chord) return key;
    }
    return null;
  }

  /// Gives [chord] to [action]; returns the action that lost it, if any.
  PlayerAction? bind(PlayerAction action, KeyChord chord) {
    final holder = actionOf(chord);
    final loser = holder == action ? null : holder;
    _save({...state, ?loser: null, action: chord});
    return loser;
  }

  /// Back to the default; returns the action that lost that key, if any.
  PlayerAction? reset(PlayerAction action) => bind(action, action.preset);

  void resetAll() => _save({for (final a in PlayerAction.values) a: a.preset});

  void _save(Map<PlayerAction, KeyChord?> next) {
    state = next;
    MiruSettings.setSettingSync(
      SettingKey.playerShortcuts,
      jsonEncode({
        for (final MapEntry(:key, :value) in next.entries)
          if (value != key.preset) key.name: value?.id ?? '',
      }),
    );
  }
}

final playerFitWidthProvider = NotifierProvider<PlayerFitWidth, bool>(
  PlayerFitWidth.new,
);

/// Desktop: the picture spans the player's width and loses what is too tall,
/// instead of showing whole between black bars.
class PlayerFitWidth extends Notifier<bool> {
  @override
  bool build() =>
      MiruSettings.getSetting<bool>(SettingKey.playerFitWidth) ?? false;

  void toggle() {
    state = !state;
    MiruSettings.setSettingSync(SettingKey.playerFitWidth, '$state');
  }
}
