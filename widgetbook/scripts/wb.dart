#!/usr/bin/env dart

// Agent-facing helper for the miru Widgetbook.
//
// Wraps the three things an agent needs to inspect a story without ever
// tapping the widgetbook sidebar by hand:
//
//   dart run scripts/wb.dart list                  # every story path
//   dart run scripts/wb.dart select <path>         # navigate to a story
//   dart run scripts/wb.dart tree                  # render + widget tree
//   dart run scripts/wb.dart screenshot [out.png]  # capture the story
//
// `list` and `select` talk to the widgetbook through two files the
// StorySwitcher (lib/story_switcher.dart) keeps fresh:
//   /tmp/miru_wb_tree.json  — all leaf story paths (list)
//   /tmp/miru_wb_story      — the path to navigate to (select)
//
// `tree` and `screenshot` shell out to the marionette CLI bound to the
// widgetbook instance (`marionette -i miru-widgetbook ...`).
//
// Run from the widgetbook/ directory: `cd widgetbook && dart run scripts/wb.dart list`

import 'dart:convert';
import 'dart:io';

// The marionette instance name for the catalog. Two names exist across
// sessions ('miru-widgetbook' legacy, 'miru-wb' current); whichever answers
// `doctor` wins, so the helper survives a re-registration.
const _instanceCandidates = ['miru-wb', 'miru-widgetbook'];
String _instance = _instanceCandidates.first;
const _storyFile = '/tmp/miru_wb_story';
const _treeFile = '/tmp/miru_wb_tree.json';

Future<void> main(List<String> args) async {
  await _resolveInstance();
  if (args.isEmpty) {
    _usage();
    exit(64);
  }
  switch (args.first) {
    case 'list':
      await _list();
    case 'select':
      await _select(args);
    case 'tree':
      await _tree();
    case 'screenshot':
      await _screenshot(args);
    case 'help':
    case '--help':
    case '-h':
      _usage();
    default:
      stderr.writeln('unknown command: ${args.first}');
      _usage();
      exit(64);
  }
}

/// Picks the first registered-and-reachable instance name.
Future<void> _resolveInstance() async {
  for (final name in _instanceCandidates) {
    final probe = await Process.run('marionette', ['-i', name, 'doctor']);
    if (probe.exitCode == 0 &&
        !probe.stdout.contains('unreachable') &&
        !probe.stdout.contains('refused')) {
      _instance = name;
      return;
    }
  }
  // Leave the default; the caller's error message names it.
}

Future<void> _list() async {
  final file = File(_treeFile);
  if (!file.existsSync()) {
    stderr.writeln(
      'no tree file at $_treeFile — is the widgetbook running '
      '(marionette -i $_instance doctor)?',
    );
    exit(1);
  }
  final raw = file.readAsStringSync();
  final paths = (jsonDecode('[$raw]') as List).cast<String>();
  stdout.writeln('${paths.length} stories:');
  for (final p in paths) {
    stdout.writeln('  $p');
  }
}

Future<void> _select(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('usage: wb.dart select <story-path>');
    exit(64);
  }
  final path = args.sublist(1).join(' ');
  await File(_storyFile).writeAsString('$path\n');
  // Give the switcher's 300ms poll a moment, then confirm.
  await Future<void>.delayed(const Duration(milliseconds: 700));
  stdout.writeln('selected: $path');
}

Future<void> _tree() async {
  final result = await Process.run('marionette', [
    '-i',
    _instance,
    'get-interactive-elements',
  ]);
  if (result.exitCode != 0) {
    stderr.writeln(result.stderr);
    exit(result.exitCode);
  }
  stdout.writeln(result.stdout);
}

Future<void> _screenshot(List<String> args) async {
  final out = args.length > 1 ? args[1] : '/tmp/wb_shot.png';
  final result = await Process.run('marionette', [
    '-i',
    _instance,
    'take-screenshots',
    '-o',
    out,
  ]);
  if (result.exitCode != 0) {
    stderr.writeln(result.stderr);
    exit(result.exitCode);
  }
  // The window capture carries CATALOG CHROME (sidebar, knobs panel) around
  // the story, and the story's own bounds depend on BOTH the chrome state
  // (Ctrl+Shift+W) and the layout (Ctrl+Shift+D). Rather than bookkeeping
  // all four combinations, detect the story frame itself: widgetbook draws a
  // green border around the story canvas, so crop to that border's bbox.
  // `--full` skips the crop when the chrome itself is the subject.
  final crop = !args.contains('--full');
  if (crop) {
    final cropped = await Process.run('python3', [
      '-c',
      _cropScript(out),
    ]);
    if (cropped.exitCode != 0) {
      stderr.writeln('crop failed: ${cropped.stderr}');
      // Keep the uncropped capture rather than losing the shot.
    } else {
      stdout.write(cropped.stdout);
    }
  }
  stdout.write(result.stdout);
}

/// Crops [out] to the story canvas by locating widgetbook's green frame
/// border in the pixels — layout- and chrome-state independent.
String _cropScript(String path) => '''
from PIL import Image
im = Image.open("$path").convert("RGB")
w, h = im.size
pts = []
for y in range(0, h, 2):
    for x in range(0, w, 2):
        r, g, b = im.getpixel((x, y))
        if g > 120 and g - r > 50 and g - b > 40:
            pts.append((x, y))
if not pts:
    print("no story frame border found; keeping full window")
else:
    xs = [p[0] for p in pts]
    # The story canvas spans the full window height; the green border only
    # bounds it horizontally (widgetbook letterboxes vertically when the
    # window is shorter than the canvas, and the badge band lives above).
    pad = 1
    x0, x1 = max(min(xs) - pad, 0), min(max(xs) + pad + 1, w)
    shot = im.crop((x0, 0, x1, h))
    # Trim uniform letterbox rows top/bottom (a row is letterbox when >98%%
    # of its pixels are the same near-uniform colour AND contain no light
    # story content).
    import collections
    sw, sh = shot.size
    def row_content(y):
        px = [shot.getpixel((x, y)) for x in range(0, sw, 4)]
        light = sum(1 for p in px if sum(p) > 200)
        return light
    top = 0
    while top < sh // 2 and row_content(top) < 3:
        top += 1
    bot = sh
    while bot > sh // 2 and row_content(bot - 1) < 3:
        bot -= 1
    if bot - top > 40:
        shot = shot.crop((0, top, sw, bot))
    shot.save("$path")
    print(f"cropped {w}x{h} -> {shot.size[0]}x{shot.size[1]}")
''';

void _usage() {
  stdout.writeln('''
miru Widgetbook helper (agent-facing)

  dart run scripts/wb.dart list                  list every story path
  dart run scripts/wb.dart select <path>         navigate to a story
  dart run scripts/wb.dart tree                  dump render/widget tree
  dart run scripts/wb.dart screenshot [out.png]  capture the story

Requires the widgetbook running and registered with marionette as
"$_instance" (marionette -i $_instance doctor).
''');
}
