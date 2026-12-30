import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:path/path.dart' as p;

/// The card Miru draws on, from the next start. Not a setting: it belongs to
/// this machine and is needed before the core. Linux: a file that
/// linux/gpu_pick.cc reads before the window exists. Windows: the per-app
/// choice of its own Graphics page, power saving or high performance, which
/// windows/runner/gpu_pick.cpp hands to Flutter.
class GraphicsCard {
  const GraphicsCard(this.id, this.name);

  /// Linux: PCI address, 0000:01:00.0. Windows: its preference number.
  final String id;
  final String name;

  static const automatic = 'automatic';

  static String get _dir {
    final config = Platform.environment['XDG_CONFIG_HOME'] ?? '';
    return p.join(
      config.isNotEmpty
          ? config
          : p.join(Platform.environment['HOME'] ?? '', '.config'),
      'miru.alpha',
    );
  }

  static File get _pick => File(p.join(_dir, 'gpu'));
  static File get _starting => File(p.join(_dir, 'gpu.starting'));

  /// Empty where there is nothing to choose.
  static final List<GraphicsCard> all = Platform.isWindows
      ? const [
          GraphicsCard('1', 'settings.player.graphics_card.power_saving'),
          GraphicsCard('2', 'settings.player.graphics_card.high_performance'),
        ]
      : _find();

  static List<GraphicsCard> _find() {
    if (!Platform.isLinux) return const [];
    try {
      final ids = <String>{
        for (final e in Directory('/sys/class/drm').listSync())
          if (RegExp(r'^card\d+$').hasMatch(p.basename(e.path)))
            p.basename(
              Link(p.join(e.path, 'device')).resolveSymbolicLinksSync(),
            ),
      }.where(RegExp(r'^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\.\d$').hasMatch);
      final names = {for (final id in ids.toList()..sort()) id: _name(id)};
      return [
        for (final MapEntry(key: id, value: name) in names.entries)
          GraphicsCard(
            id,
            // two alike: add the bus number, no dots (the menu translates)
            names.values.where((n) => n == name).length > 1
                ? '$name (${id.split(':')[1]})'
                : name,
          ),
      ];
    } catch (e) {
      logger.warning('graphics cards not listed: $e');
      return const [];
    }
  }

  static String _name(String id) {
    final nvidia = File('/proc/driver/nvidia/gpus/$id/information');
    if (nvidia.existsSync()) {
      final model = RegExp(
        r'^Model:\s*(.+)$',
        multiLine: true,
      ).firstMatch(nvidia.readAsStringSync());
      if (model != null) return model[1]!.trim();
    }
    final vendor = File('/sys/bus/pci/devices/$id/vendor').readAsStringSync();
    return switch (vendor.trim()) {
      '0x8086' => 'Intel',
      '0x1002' => 'AMD',
      '0x10de' => 'NVIDIA',
      _ => 'GPU',
    };
  }

  static String get current {
    if (Platform.isWindows) return _WindowsPreference.read() ?? automatic;
    try {
      final id = _pick.readAsStringSync().trim();
      if (all.any((c) => c.id == id)) return id;
    } on FileSystemException {
      // none picked
    }
    return automatic;
  }

  /// Whether it could be stored.
  static bool pick(String id) {
    if (Platform.isWindows) {
      return _WindowsPreference.write(id == automatic ? '0' : id);
    }
    try {
      if (id != automatic) {
        _pick.parent.createSync(recursive: true);
        _pick.writeAsStringSync(id);
      } else if (_pick.existsSync()) {
        _pick.deleteSync();
      }
      return true;
    } on FileSystemException catch (e) {
      logger.warning('graphics card not stored: $e');
      return false;
    }
  }

  /// The picked card draws: tells gpu_pick.cc to keep it.
  static Future<void> confirmStart() async {
    if (!Platform.isLinux || !_starting.existsSync()) return;
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    try {
      _starting.deleteSync();
    } on FileSystemException {
      // already gone
    }
  }
}

/// HKCU, one value per program: "GpuPreference=2;", maybe among others.
class _WindowsPreference {
  static const _key = r'HKCU\Software\Microsoft\DirectX\UserGpuPreferences';
  static final _mine = RegExp(r'GpuPreference=(\d+);?');

  static String _stored() {
    final result = Process.runSync('reg', [
      'query',
      _key,
      '/v',
      Platform.resolvedExecutable,
    ]);
    if (result.exitCode != 0) return '';
    return RegExp(r'REG_SZ\s+(.*)')
            .firstMatch('${result.stdout}')?[1]
            ?.trim() ??
        '';
  }

  static String? _known;

  static String? read() {
    final id = _known ??= _mine.firstMatch(_stored())?[1] ?? '0';
    return id == '1' || id == '2' ? id : null;
  }

  static bool write(String id) {
    final others = _stored().replaceAll(_mine, '');
    final result = Process.runSync('reg', [
      'add',
      _key,
      '/v',
      Platform.resolvedExecutable,
      '/t',
      'REG_SZ',
      '/d',
      '${others}GpuPreference=$id;',
      '/f',
    ]);
    if (result.exitCode != 0) {
      logger.warning('graphics card not stored: ${result.stderr}');
      return false;
    }
    _known = id;
    return true;
  }
}
