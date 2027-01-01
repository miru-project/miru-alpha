import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:path/path.dart' as p;

/// Where the viewer stopped; no duration when the player does not say.
typedef ExternalStop = ({Duration position, Duration duration});

typedef ExternalSubtitle = ({String name, String url});

/// What another player needs to go on with a video.
class ExternalVideo {
  const ExternalVideo({
    required this.title,
    this.url = '',
    this.path,
    this.headers = const {},
    this.subtitles = const [],
    this.position = Duration.zero,
  });

  final String title;
  final String url;

  /// A file here instead of [url].
  final String? path;
  final Map<String, String> headers;

  /// The one to show comes first.
  final List<ExternalSubtitle> subtitles;
  final Duration position;
}

class ExternalPlayerMissing implements Exception {}

/// The player videos open in. The stored id; off = Miru's own.
enum ExternalPlayer {
  off('built-in', ''),
  mpv('mpv', 'mpv', package: 'is.xyz.mpv', flatpak: 'io.mpv.Mpv'),
  vlc('vlc', 'VLC', package: 'org.videolan.vlc', flatpak: 'org.videolan.VLC'),

  /// Android asks which
  other('other', '');

  const ExternalPlayer(this.id, this._name, {this.package, this.flatpak});

  /// Stored: don't change.
  final String id;
  final String _name;
  final String? package;
  final String? flatpak;

  static const _channel = MethodChannel('miru.alpha/externalPlayer');

  static bool get supported =>
      Platform.isAndroid || Platform.isLinux || Platform.isWindows;

  static List<ExternalPlayer> get options => [
    for (final it in values)
      if (it != other || Platform.isAndroid) it,
  ];

  static ExternalPlayer current() {
    if (!supported) return off;
    final id = MiruSettings.getSetting<String>(SettingKey.videoPlayer);
    return options.firstWhereOrNull((it) => it.id == id) ?? off;
  }

  String get title =>
      _name.isEmpty ? 'settings.player.external.$name'.i18n : _name;

  /// Where the viewer stopped, if the player tells (Android). Throws
  /// [ExternalPlayerMissing] when it is not installed.
  Future<ExternalStop?> open(ExternalVideo video) async {
    if (video.path == null && !_isWeb(video.url)) {
      throw ArgumentError('no address to hand over');
    }
    if (Platform.isAndroid) return _openAndroid(video);
    final command = await _command();
    if (command == null) throw ExternalPlayerMissing();
    await Process.start(command.first, [
      ...command.skip(1),
      ...arguments(video),
    ], mode: ProcessStartMode.detached);
    return null;
  }

  /// Addresses come from extensions: nothing else may reach a command line.
  static bool _isWeb(String url) =>
      url.startsWith('http://') || url.startsWith('https://');

  /// The command line after the program's name.
  List<String> arguments(ExternalVideo video) {
    final source = video.path ?? video.url;
    final start = (video.position.inMilliseconds / 1000).toStringAsFixed(1);
    final subtitles = [
      for (final it in video.subtitles)
        if (_isWeb(it.url)) it.url,
    ];
    if (this == vlc) {
      // the only two headers it takes
      final headers = {
        for (final MapEntry(:key, :value) in video.headers.entries)
          key.toLowerCase(): value,
      };
      return [
        source,
        ':meta-title=${video.title}',
        ':start-time=$start',
        if (headers['referer'] case final it?) ':http-referrer=$it',
        if (headers['user-agent'] case final it?) ':http-user-agent=$it',
        if (subtitles.isNotEmpty) ':input-slave=${subtitles.join('#')}',
      ];
    }
    return [
      '--force-media-title=${video.title}',
      '--start=$start',
      for (final MapEntry(:key, :value) in video.headers.entries)
        '--http-header-fields-append=$key: $value',
      for (final it in subtitles) '--sub-file=$it',
      '--',
      source,
    ];
  }

  /// Null = not installed.
  Future<List<String>?> _command() async {
    final env = Platform.environment;
    if (Platform.isLinux) {
      for (final dir in (env['PATH'] ?? '').split(':')) {
        final file = p.join(dir, id);
        if (dir.isNotEmpty && File(file).existsSync()) return [file];
      }
      for (final root in [
        '/var/lib/flatpak',
        p.join(env['HOME'] ?? '', '.local/share/flatpak'),
      ]) {
        if (Directory(p.join(root, 'app', flatpak)).existsSync()) {
          return ['flatpak', 'run', flatpak!];
        }
      }
      return null;
    }
    final exe = '$id.exe';
    final folder = this == vlc ? p.join('VideoLAN', 'VLC') : 'mpv';
    final file = [
      for (final dir in (env['PATH'] ?? env['Path'] ?? '').split(';'))
        if (dir.isNotEmpty) p.join(dir, exe),
      for (final root in [
        env['ProgramFiles'],
        env['ProgramFiles(x86)'],
        env['LOCALAPPDATA'],
      ])
        if (root != null) p.join(root, folder, exe),
    ].firstWhereOrNull((it) => File(it).existsSync());
    if (file != null) return [file];
    final registered = await _registered(exe);
    return registered == null ? null : [registered];
  }

  /// Windows: where the installer said it is.
  static Future<String?> _registered(String exe) async {
    for (final root in ['HKCU', 'HKLM']) {
      final result = await Process.run('reg', [
        'query',
        '$root\\Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\$exe',
        '/ve',
      ]);
      final path = RegExp(r'REG_(?:EXPAND_)?SZ\s+"?([^"\r\n]+)')
          .firstMatch('${result.stdout}')?[1]
          ?.trim();
      if (path != null && File(path).existsSync()) return path;
    }
    return null;
  }

  static const _local = {'127.0.0.1', 'localhost'};

  Future<ExternalStop?> _openAndroid(ExternalVideo video) async {
    final subtitles = video.subtitles.where((it) => _isWeb(it.url)).toList();
    try {
      final stop = await _channel.invokeListMethod<int>('open', {
        'url': video.url,
        'path': video.path,
        'package': package,
        'title': video.title,
        'position': video.position.inMilliseconds,
        'headers': [
          for (final MapEntry(:key, :value) in video.headers.entries) ...[
            key,
            value,
          ],
        ],
        // through the core: Miru has to stay awake
        if (video.path == null && _local.contains(Uri.parse(video.url).host))
          'notification': 'watch.external_streaming'.i18n,
        'subtitles': [for (final it in subtitles) it.url],
        'subtitleNames': [for (final it in subtitles) it.name],
      });
      return stop == null
          ? null
          : (
              position: Duration(milliseconds: stop[0]),
              duration: Duration(milliseconds: stop[1]),
            );
    } on PlatformException catch (e) {
      if (e.code == 'NOT_FOUND') throw ExternalPlayerMissing();
      rethrow;
    }
  }
}
