import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:path/path.dart' as p;

class MiruSettings {
  static Map<String, String> _settingsCache = {};

  /// Appearance/locale keys mirrored into the on-disk session file
  /// (`session_settings.json`, next to the DB). They are the settings the
  /// app reads SYNCHRONOUSLY during the connecting window (theme, colors,
  /// language for the i18n delegate), so a local copy lets the first frames
  /// render the user's real appearance before the backend answers.
  /// Deliberately small — everything else stays backend-authoritative.
  static const Set<String> _sessionKeys = {
    SettingKey.theme,
    SettingKey.baseColor,
    SettingKey.accentColor,
    SettingKey.baseColorTintStrength,
    SettingKey.language,
    SettingKey.mobiletitleIsonTop,
  };

  /// Test seam: overrides the session file location (the real path needs
  /// the platform directory plugins).
  @visibleForTesting
  static String? sessionFilePathOverride;

  static String get _sessionFilePath =>
      sessionFilePathOverride ??
      p.join(MiruDirectory.getDirectory, 'session_settings.json');

  /// Loads the session copy into the cache. Bootstrap runs this before
  /// `runApp`, after [seedDefaults]: precedence is defaults < session file <
  /// backend DB (the gate overlays DB values once connected).
  static void loadSessionSettings() {
    try {
      final file = File(_sessionFilePath);
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map) return;
      for (final key in _sessionKeys) {
        final value = decoded[key];
        if (value != null) _settingsCache[key] = value.toString();
      }
      logger.info('Session settings loaded from $_sessionFilePath');
    } catch (e) {
      logger.warning('Failed to read session settings: $e');
    }
  }

  /// Writes the session-tracked keys from the cache to the session file.
  /// Called on every tracked write and after the backend settings load, so
  /// the copy always mirrors the last-known truth.
  static void persistSessionSettings() {
    try {
      final values = {
        for (final key in _sessionKeys)
          if (_settingsCache[key] != null) key: _settingsCache[key]!,
      };
      File(_sessionFilePath).writeAsStringSync(jsonEncode(values));
    } catch (e) {
      logger.warning('Failed to write session settings: $e');
    }
  }

  static bool _isSessionTracked(String key) => _sessionKeys.contains(key);
  static Future<void> getAllSetting() async {
    try {
      final response = await MiruGrpcClient.appSettingClient.getAppSetting(
        proto.GetAppSettingRequest(),
      );
      final Map<String, String> result = {};
      for (final s in response.settings) {
        result[s.key] = s.value;
      }
      _settingsCache = result;
    } catch (e) {
      logger.info('Failed to fetch app settings via gRPC: $e');
    }
  }

  // Update key and value in miru core by HTTP
  static Future<void> setSetting(String key, dynamic value) async {
    try {
      await MiruGrpcClient.appSettingClient.setAppSetting(
        proto.SetAppSettingRequest()
          ..settings.add(proto.AppSetting(key: key, value: value.toString())),
      );
      _settingsCache[key] = value.toString();
      if (_isSessionTracked(key)) persistSessionSettings();
    } catch (e) {
      logger.info('Failed to set setting $key to $value via gRPC: $e');
    }
  }

  static Future<void> ensureInitialized() async {
    await getAllSetting();
    await _initSettings();
    // Keep the session copy in step with the authoritative DB values.
    persistSessionSettings();
    logger.info('Settings initialized');
  }

  static final Map<String, dynamic> _defaultSettings = {
    SettingKey.miruRepoUrl: "https://miru-repo.0n0.dev",
    SettingKey.tmdbKey: "",
    SettingKey.autoCheckUpdate: 'true',
    // Version the user chose to skip in the launch prompt ('' = never).
    SettingKey.ignoredUpdateVersion: '',
    SettingKey.laterUpdateVersion: '',
    SettingKey.language: 'en',
    SettingKey.novelFontSize: "18.0",
    SettingKey.theme: 'system',
    SettingKey.enableNSFW: 'false',
    SettingKey.videoPlayer: 'built-in',
    SettingKey.listMode: "grid",
    SettingKey.keyI: "10.0",
    SettingKey.keyJ: "-10.0",
    SettingKey.arrowLeft: "-2.0",
    SettingKey.arrowRight: "2.0",
    SettingKey.playerSeekStep: "10",
    SettingKey.playerSeekFeedback: "true",
    SettingKey.playerPip: "false",
    SettingKey.playerResolution: "none",
    SettingKey.playerUpscale: "off",
    SettingKey.playerVolume: "1.0",
    SettingKey.playerShortcuts: "{}",
    SettingKey.playerFitWidth: "false",
    SettingKey.mangaReadingMode: "standard",
    SettingKey.aniListToken: '',
    SettingKey.aniListUserId: '',
    SettingKey.autoTracking: 'true',
    SettingKey.trackingService: 'anilist',
    SettingKey.windowSize: "1280,720",
    SettingKey.androidWebviewUA: "Mozilla/5.0 (Linux; Android 13; Android) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.6099.43 Mobile Safari/537.36",
    SettingKey.windowsWebviewUA: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36 Edg/120.0.0.0",
    SettingKey.proxy: '',
    SettingKey.proxyActivate: 'false',
    SettingKey.proxyList: {}.toString(),
    SettingKey.saveLog: 'true',
    SettingKey.captureCrash: 'true',
    SettingKey.subtitleFontSize: "46.0",
    SettingKey.subtitleFontColor: Colors.white.toARGB32().toString(),
    SettingKey.subtitleFontWeight: 'bold',
    SettingKey.subtitleBackgroundColor: Colors.black.toARGB32().toString(),
    SettingKey.subtitleBackgroundOpacity: "0.5",
    SettingKey.subtitleTextAlign: TextAlign.center.index.toString(),
    SettingKey.subtitleCustomized: 'false',
    SettingKey.subtitleFontFamily: '',
    SettingKey.subtitleVerticalAlign: 'bottom',
    SettingKey.subtitleItalic: 'false',
    SettingKey.subtitleUnderline: 'false',
    SettingKey.subtitleStrikeout: 'false',
    SettingKey.subtitleOutlineSize: "1.2",
    SettingKey.subtitleOutlineColor: Colors.black.toARGB32().toString(),
    SettingKey.subtitleDelay: "0.0",
    SettingKey.accentColor: "none",
    SettingKey.baseColor: "zinc",
    SettingKey.baseColorTintStrength: "0.5",
    SettingKey.mobiletitleIsonTop: "true",
    SettingKey.btServerLink: "https://github.com/miru-project/bt-server",
    SettingKey.maxConnection: "3",
    SettingKey.showDeleteExtensionDialog: "true",
    SettingKey.pinnedExtension: {}.toString(),
    SettingKey.hiddenExtension: {}.toString(),
    SettingKey.searchHistory: '[]',
    SettingKey.recentExtensions: '[]',
    SettingKey.homeShortcuts: '[]',
    SettingKey.favoriteGroupOrder: '[]',
    SettingKey.pinnedFilters: '{}',
    SettingKey.detailEpisodeLayout: 'grid',
    SettingKey.historyLayout: 'list',
    SettingKey.downloadsSplit: '0.6',
    SettingKey.detailNewestFirst: 'false',
    SettingKey.showPageNumber: "false",
    SettingKey.novelReadingMode: "webToon",
    SettingKey.novelLineHeight: "1.6",
    SettingKey.novelFontFamily: 'serif',
    SettingKey.novelTheme: 'midnight',
    SettingKey.novelMargin: "20.0",
    SettingKey.novelKeepScreenOn: "true",
    SettingKey.novelTapToTurnPage: "true",
    SettingKey.novelVolumeKeysTurnPage: "false",
    SettingKey.novelBookmarks: "",
    SettingKey.downloadPath: "",
    SettingKey.downloadQuality: "",
    SettingKey.downloadConcurrent: "3",
    SettingKey.downloadNetworkPolicy: 'wifiOnly',
    SettingKey.mangaFitMode: "fitWidth",
    SettingKey.mangaCanvasBackground: "black",
    // Brightness defaults to auto: the reader should not take the screen's
    // brightness over on first open, and manual at 100% is a no-op that only
    // wins the argument with the system setting. Set it explicitly from the
    // reader's brightness control when the reader wants a specific value.
    SettingKey.mangaBrightnessMode: "auto",
    SettingKey.mangaBrightness: "100",
    // No gap between pages: a reader page is the content edge to edge, and the
    // default 12pt drew a black gutter down both sides of every page.
    SettingKey.mangaPageGap: "0",
    SettingKey.mangaInvertColors: "false",
    SettingKey.mangaKeepScreenOn: "true",
    SettingKey.mangaTapToTurnPage: "true",
    SettingKey.mangaBookmarks: "",
    // readerPillAnchor: which snap slot the draggable progress pill rests on.
    // Name of one of `ReaderPillAnchor`: `line` (vertical center line,
    // y along the safe-area segment from `readerPillLineY`) or one of the
    // four corners. Legacy `bottomCenter` maps onto `line` at fraction 1.0.
    SettingKey.readerPillAnchor: "line",
    // readerPillLineY: rest fraction along the vertical center line,
    // 0 = top end of the safe-area segment, 1 = bottom end.
    SettingKey.readerPillLineY: "1.0",
    SettingKey.lastBackup: "",
    SettingKey.autoBackupInterval: "off",
    SettingKey.autoBackupFolder: "",
    SettingKey.autoBackupTime: "",
    SettingKey.autoBackupFiles: "",
  };

  /// Logins and addresses: in a backup only when the user asks for them. The
  /// core stores the two lower-case ones itself.
  static const _loginKeys = {
    SettingKey.tmdbKey,
    SettingKey.aniListToken,
    SettingKey.aniListUserId,
    SettingKey.proxy,
    SettingKey.proxyActivate,
    SettingKey.proxyList,
    'anilist_token',
    'tmdb_session_id',
  };

  /// Only right for this device or this install.
  static const _deviceKeys = {
    SettingKey.windowSize,
    SettingKey.downloadPath,
    SettingKey.downloadsSplit,
    SettingKey.videoPlayer,
    SettingKey.playerVolume,
    SettingKey.androidWebviewUA,
    SettingKey.windowsWebviewUA,
    SettingKey.ignoredUpdateVersion,
    SettingKey.laterUpdateVersion,
    SettingKey.lastBackup,
    SettingKey.autoBackupInterval,
    SettingKey.autoBackupFolder,
    SettingKey.autoBackupTime,
    SettingKey.autoBackupFiles,
  };

  /// Settings a backup may hold. A new setting that is secret or bound to the
  /// device belongs in one of the sets above.
  static Set<String> backupKeys({required bool logins}) => {
    ..._defaultSettings.keys.toSet().difference(_loginKeys),
    if (logins) ..._loginKeys,
  }.difference(_deviceKeys);

  static Future<void> _initSettings() async {
    for (final entry in _defaultSettings.entries) {
      if (_settingsCache[entry.key] == null) {
        _settingsCache[entry.key] = entry.value;
      }
    }
  }

  /// Bumped on every write. [MiruSettings] is a static map with no listeners,
  /// so a widget that reads a setting in `build` has no way to know it changed;
  /// watching this counter is what makes such a widget rebuild. Read it through
  /// [settingsRevisionProvider] rather than directly.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void setSettingSync(String key, String value) {
    _settingsCache[key] = value;
    if (_isSessionTracked(key)) persistSessionSettings();
    setSetting(key, value);
    revision.value++;
  }

  /// Test-only: seeds the in-memory settings cache with the default values
  /// without contacting the gRPC backend.
  /// Re-seeds the cache with the shipped defaults for a fresh test case.
  ///
  /// This **replaces** the cache rather than filling in what is missing: reader
  /// settings are persisted, so a value one test writes would otherwise be
  /// inherited by the next one and make it pass or fail depending on order.
  ///
  /// [values] go on top, in memory only: [setSettingSync] would also write
  /// them to a backend that happens to be running.
  static void seedDefaultsForTest([Map<String, String> values = const {}]) {
    _settingsCache
      ..clear()
      ..addAll(_defaultSettings.map((key, value) => MapEntry(key, '$value')))
      ..addAll(values);
  }

  /// Seeds the settings cache with the shipped defaults WITHOUT contacting
  /// the backend (missing keys only — never overwrites a fetched value).
  ///
  /// The bootstrap runs this before `runApp`: the init page is gone, so the
  /// first frames read theme/language synchronously while the connection gate
  /// is still pending. [ensureInitialized] later overlays the user's
  /// persisted values on top of the same defaults.
  static void seedDefaults() {
    for (final entry in _defaultSettings.entries) {
      _settingsCache[entry.key] ??= '${entry.value}';
    }
  }

  static T? getSetting<T>(String key) {
    final value = _settingsCache[key];
    if (value == null) {
      return null;
    }
    return convertStringToObj<T>(value);
  }

  static T getSettingSync<T>(String key) {
    final value = _settingsCache[key];
    if (value == null) {
      throw Exception('Setting $key not found');
    }
    return convertStringToObj<T>(value);
  }

  /// Returns the recent extension package names (newest first), persisted as a
  /// JSON array under [SettingKey.recentExtensions].
  static List<String> getRecentExtensions() {
    final raw = _settingsCache[SettingKey.recentExtensions];
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  /// JSON array under [SettingKey.homeShortcuts]; empty = default layout.
  static List<String> getHomeShortcuts() {
    final raw = _settingsCache[SettingKey.homeShortcuts];
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return const [];
  }

  static void setHomeShortcuts(List<String> ids) =>
      setSettingSync(SettingKey.homeShortcuts, jsonEncode(ids));

  /// Favorite-group order (group keys, first = leftmost); empty = DB order.
  static List<String> getFavoriteGroupOrder() {
    final raw = _settingsCache[SettingKey.favoriteGroupOrder];
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return const [];
  }

  static void setFavoriteGroupOrder(List<String> keys) =>
      setSettingSync(SettingKey.favoriteGroupOrder, jsonEncode(keys));

  /// Filter keys pinned for extension [pkg], newest pin first.
  static List<String> getPinnedFilters(String pkg) {
    final raw = _settingsCache[SettingKey.pinnedFilters];
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded[pkg] is List) {
        return (decoded[pkg] as List).map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  /// Pins [key] to the front of [pkg]'s filter menu, or unpins it.
  static void togglePinnedFilter(String pkg, String key) {
    Map<String, dynamic> all = {};
    try {
      final decoded = jsonDecode(
        _settingsCache[SettingKey.pinnedFilters] ?? '{}',
      );
      if (decoded is Map) all = Map<String, dynamic>.from(decoded);
    } catch (_) {}
    final current = getPinnedFilters(pkg);
    final next = current.contains(key)
        ? current.where((k) => k != key).toList()
        : [key, ...current];
    if (next.isEmpty) {
      all.remove(pkg);
    } else {
      all[pkg] = next;
    }
    setSettingSync(SettingKey.pinnedFilters, jsonEncode(all));
  }

  /// Pushes [pkg] to the front of the recent extensions list, dedupes, and
  /// persists the result capped at [SettingKey.recentExtensionsMax].
  static void addRecentExtension(String pkg) {
    final next = [
      pkg,
      ...getRecentExtensions().where((e) => e != pkg),
    ].take(SettingKey.recentExtensionsMax).toList();
    setSettingSync(SettingKey.recentExtensions, jsonEncode(next));
  }

  static T convertStringToObj<T>(String value) {
    final type = T;

    switch (type) {
      case const (bool):
        return (value == 'true') as T;
      case const (double):
        return double.parse(value) as T;
      case const (int):
        return int.parse(value) as T;
      case const (String):
        return value as T;
      case const (Color):
        return Color(int.parse(value)) as T;
      case const (List<String>):
        return value.split(',').map((e) => e.trim()).toList() as T;
      case const (Set<String>):
        final val = value.substring(1, value.length - 1);
        if (val.isEmpty) {
          return <String>{} as T;
        }
        return val.split(',').map((e) => e.trim()).toSet() as T;
      case const (MangaReadMode):
        return (MangaReadMode.values
                    .where((e) => e.name == value)
                    .firstOrNull ??
                MangaReadMode.standard)
            as T;
      case const (NovelReadMode):
        return (NovelReadMode.values
                    .where((e) => e.name == value)
                    .firstOrNull ??
                // Standard, not webtoon: every other mode parser in this switch
                // falls back to its first value, and a value that cannot be
                // understood should not silently change the reading mode.
                NovelReadMode.standard)
            as T;
      case const (NovelFontFamily):
        return (NovelFontFamily.values
                    .where((e) => e.name == value)
                    .firstOrNull ??
                NovelFontFamily.serif)
            as T;
      case const (NovelTheme):
        return (NovelTheme.values.where((e) => e.name == value).firstOrNull ??
                NovelTheme.midnight)
            as T;
      case const (MangaFitMode):
        return (MangaFitMode.values.where((e) => e.name == value).firstOrNull ??
                MangaFitMode.fitWidth)
            as T;
      case const (MangaCanvasBackground):
        return (MangaCanvasBackground.values
                    .where((e) => e.name == value)
                    .firstOrNull ??
                MangaCanvasBackground.black)
            as T;
      case const (MangaBrightnessMode):
        return (MangaBrightnessMode.values
                    .where((e) => e.name == value)
                    .firstOrNull ??
                // `auto`, matching the shipped default and the first value of the
                // enum, so a value that cannot be understood does not silently
                // take the screen's brightness over.
                MangaBrightnessMode.auto)
            as T;
      default:
        throw Exception('Unknown $T');
    }
  }
}

class SettingKey {
  static const theme = "Theme";
  static const miruRepoUrl = "MiruRepoUrl";
  static const tmdbKey = 'TMDBKey';
  static const autoCheckUpdate = 'AutoCheckUpdate';

  /// Version tag the user ignored in the launch update prompt (`v`-less, e.g.
  /// `2.1.0`). A newer release clears the effect on its own.
  static const ignoredUpdateVersion = 'IgnoredUpdateVersion';

  /// Version tag the user pressed *Later* on. Only the launch prompt is
  /// silenced — the settings banner keeps offering the update — and a newer
  /// release raises the prompt again on its own.
  static const laterUpdateVersion = 'LaterUpdateVersion';
  static const language = 'Language';
  static const novelFontSize = 'NovelFontSize';
  static const enableNSFW = 'EnableNSFW';

  /// id of an `ExternalPlayer`
  static const videoPlayer = 'VideoPlayer';
  static const databaseVersion = 'DatabaseVersion';

  /// ISO 8601 time of the last backup, empty before the first
  static const lastBackup = 'LastBackup';

  /// Automatic backup: name of an `AutoBackupInterval`, its folder, ISO 8601
  /// time of the last one, JSON list of the files it wrote (oldest first)
  static const autoBackupInterval = 'AutoBackupInterval';
  static const autoBackupFolder = 'AutoBackupFolder';
  static const autoBackupTime = 'AutoBackupTime';
  static const autoBackupFiles = 'AutoBackupFiles';
  static const listMode = 'ListMode';
  static const keyI = 'KeyI';
  static const keyJ = 'KeyJ';
  static const arrowLeft = 'Arrowleft';
  static const arrowRight = 'Arrowright';

  /// Seconds the video player seeks per arrow-key press.
  static const playerSeekStep = 'PlayerSeekStep';

  /// Show the seek feedback overlay on a keyboard seek.
  static const playerSeekFeedback = 'PlayerSeekFeedback';

  /// Desktop player volume, 0..1.
  static const playerVolume = 'PlayerVolume';

  /// Desktop player: fill the width, crop the height.
  static const playerFitWidth = 'PlayerFitWidth';

  /// JSON of the keys changed from their defaults (`PlayerKeymap`).
  static const playerShortcuts = 'PlayerShortcuts';

  /// Leaving the watch page floats its video instead of ending it.
  static const playerPip = 'PlayerPip';

  /// one of `PreferredResolution.options`
  static const playerResolution = 'PlayerResolution';

  /// name of a `VideoUpscale`
  static const playerUpscale = 'PlayerUpscale';
  static const mangaReadingMode = 'ReadingMode';
  // Reader display settings, all persisted as strings by MiruSettings.
  // Fit mode is a [MangaFitMode] name, canvas a [MangaCanvasBackground] name,
  // brightness mode a [MangaBrightnessMode] name, brightness/page gap are
  // integers, the rest are booleans.
  static const mangaFitMode = 'MangaFitMode';
  static const mangaCanvasBackground = 'MangaCanvasBackground';
  static const mangaBrightnessMode = 'MangaBrightnessMode';
  static const mangaBrightness = 'MangaBrightness';
  static const mangaPageGap = 'MangaPageGap';
  static const mangaInvertColors = 'MangaInvertColors';
  static const readerPillAnchor = 'ReaderPillAnchor';
  static const readerPillLineY = 'ReaderPillLineY';
  static const mangaKeepScreenOn = 'MangaKeepScreenOn';
  static const mangaTapToTurnPage = 'MangaTapToTurnPage';
  static const mangaBookmarks = 'MangaBookmarks';
  static const aniListToken = 'AniListToken';
  static const aniListUserId = 'AniListUserId';
  static const autoTracking = 'AutoTracking';

  /// Service the tracking page shows: a `Tracker` id.
  static const trackingService = 'TrackingService';
  static const windowSize = 'WindowsSize';
  static const windowPosition = 'WindowsPosition';
  static const androidWebviewUA = "AndroidWebviewUA";
  static const windowsWebviewUA = "WindowsWebviewUA";
  static const proxy = "Proxy";
  static const saveLog = "SaveLog";
  static const captureCrash = "CaptureCrash";
  static const subtitleFontSize = "SubtitleFontSize";
  static const subtitleFontWeight = "SubtitleFontWeight";
  static const subtitleFontColor = "SubtitleFontColor";
  static const subtitleBackgroundColor = "SubtitleBackgroundColor";
  static const subtitleBackgroundOpacity = "SubtitleBackgroundOpacity";
  static const subtitleTextAlign = "SubtitleTextAlign";
  static const subtitleCustomized = "SubtitleCustomized";
  static const subtitleFontFamily = "SubtitleFontFamily";
  static const subtitleVerticalAlign = "SubtitleVerticalAlign";
  static const subtitleItalic = "SubtitleItalic";
  static const subtitleUnderline = "SubtitleUnderline";
  static const subtitleStrikeout = "SubtitleStrikeout";
  static const subtitleOutlineSize = "SubtitleOutlineSize";
  static const subtitleOutlineColor = "SubtitleOutlineColor";
  static const subtitleDelay = "SubtitleDelay";
  static const subtitleLastLanguageSelected = "SubtitleLastLanguageSelected";
  static const subtitleLastTitleSelected = "SubtitleLastTitleSelected";
  static const accentColor = "AccentColor";
  static const baseColor = "BaseColor";
  static const baseColorTintStrength = "BaseColorTintStrength";
  static const mobiletitleIsonTop = "MobileTitleIsOnTop";
  static const btServerLink = "BtServerLink";
  static const maxConnection = "MaxConnection";
  static const pinnedExtension = "PinnedExtension";

  /// Sources the user toggled invisible on the `/search` tab (the card's eye
  /// button). Stored like [pinnedExtension]; hidden sources leave both the
  /// source list and the global-search scope until restored.
  static const hiddenExtension = "HiddenExtension";
  static const showDeleteExtensionDialog = "ShowDeleteExtensionDialog";
  static const showPageNumber = 'ShowPageNumber';
  static const novelReadingMode = 'NovelReadingMode';
  // Novel reader display settings. Reading mode is a [NovelReadMode] name, font
  // family a [NovelFontFamily] name and paper a [NovelTheme] name; font size,
  // line height and margin are doubles, the rest are booleans.
  static const novelLineHeight = 'NovelLineHeight';
  static const novelFontFamily = 'NovelFontFamily';
  static const novelTheme = 'NovelTheme';
  static const novelMargin = 'NovelMargin';
  static const novelKeepScreenOn = 'NovelKeepScreenOn';
  static const novelTapToTurnPage = 'NovelTapToTurnPage';
  static const novelVolumeKeysTurnPage = 'NovelVolumeKeysTurnPage';
  static const novelBookmarks = 'NovelBookmarks';
  static const downloadPath = 'DownloadPath';

  /// Resolution the download sheet remembers ("Remember preferred quality"),
  /// e.g. `1080p`. Empty means the sheet opens on the top quality.
  static const downloadQuality = 'DownloadQuality';
  static const downloadConcurrent = 'downloadConcurrent';

  /// The download network policy, stored as the
  /// [DownloadNetworkPolicy.name] (`wifiOnly` | `mobileOnly` | `both`).
  /// The download pipeline reads it at every queue and retry point; the
  /// downloads hub's guardrail strip is the tappable shortcut to the setting.
  static const downloadNetworkPolicy = 'downloadNetworkPolicy';
  static const proxyActivate = 'ProxyActivate';
  static const proxyList = 'ProxyList';
  static const searchHistory = 'SearchHistory';
  // Most recently visited extensions (entering their latest page), stored as a
  // JSON array of package names, newest first, capped at [recentExtensionsMax].
  static const recentExtensions = 'RecentExtensions';
  static const recentExtensionsMax = 6;
  // Home Quick Access slot layout: JSON array of shortcut ids, slot order.
  static const homeShortcuts = 'HomeShortcuts';
  // Favorite-group chip order chosen by drag: JSON array of group keys.
  static const favoriteGroupOrder = 'FavoriteGroupOrder';
  // Filter sections the user pinned to the front of an extension's filter
  // menu: JSON object {package: [filterKey, ...]}, newest pin first.
  static const pinnedFilters = 'PinnedFilters';
  // Desktop detail episode layout: 'grid' (default) or 'list'.
  static const detailEpisodeLayout = 'DetailEpisodeLayout';
  // Mobile History layout: 'list' (default) or 'grid'.
  static const historyLayout = 'HistoryLayout';
  // Desktop Downloads: the list's share of the width beside an open title.
  static const downloadsSplit = 'DownloadsSplit';
  // Mobile detail: last episode first.
  static const detailNewestFirst = 'DetailNewestFirst';
}
