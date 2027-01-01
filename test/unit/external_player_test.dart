import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/external_player.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Counts what the engine is asked for; opens nothing.
class _Engine extends VideoPlayerPlatform {
  final calls = <String>[];

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    calls.add('create');
    return 1;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => const Stream.empty();

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> dispose(int playerId) async {}
}

void main() {
  const video = ExternalVideo(
    title: '--Show',
    url: 'https://a/v.m3u8',
    headers: {'Referer': 'https://site/', 'user-agent': 'UA', 'X-Key': 'a,b'},
    subtitles: [
      (name: 'English', url: 'https://a/en.srt'),
      (name: 'bad', url: '/etc/passwd'),
      (name: 'French', url: 'https://a/fr.srt'),
    ],
    position: Duration(milliseconds: 61500),
  );

  test('mpv gets every header and subtitle', () {
    expect(ExternalPlayer.mpv.arguments(video), [
      '--force-media-title=--Show',
      '--start=61.5',
      '--http-header-fields-append=Referer: https://site/',
      '--http-header-fields-append=user-agent: UA',
      '--http-header-fields-append=X-Key: a,b',
      '--sub-file=https://a/en.srt',
      '--sub-file=https://a/fr.srt',
      '--',
      'https://a/v.m3u8',
    ]);
  });

  test('VLC gets the two headers it takes', () {
    expect(ExternalPlayer.vlc.arguments(video), [
      'https://a/v.m3u8',
      ':meta-title=--Show',
      ':start-time=61.5',
      ':http-referrer=https://site/',
      ':http-user-agent=UA',
      ':input-slave=https://a/en.srt#https://a/fr.srt',
    ]);
  });

  test('only web addresses are handed over', () {
    expect(
      ExternalPlayer.mpv.open(
        const ExternalVideo(title: '', url: '--script=x'),
      ),
      throwsArgumentError,
    );
  });

  for (final (chosen, starts) in [('mpv', 0), ('vlc', 0), ('built-in', 1)]) {
    testWidgets('$chosen: the engine starts $starts times', (tester) async {
      MiruSettings.seedDefaultsForTest({SettingKey.videoPlayer: chosen});
      final engine = _Engine();
      VideoPlayerPlatform.instance = engine;
      final container = ProviderContainer();
      addTearDown(container.dispose);
      // a file: no quality list to ask for
      final provider = videoPlayerProvider(null, localPath: '/v.mp4');
      container.listen(provider, (_, _) {});
      await tester.pump(const Duration(seconds: 1));
      final player = container.read(provider.notifier);
      player
        ..play()
        ..seek(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(engine.calls.length, starts);
      expect(player.takeExternal(), starts == 0);
      expect(player.takeExternal(), isFalse);
      player.playHere();
      await tester.pump(const Duration(seconds: 1));
      expect(engine.calls.length, 1);
    });
  }

  test('built-in unless another one is chosen', () {
    MiruSettings.seedDefaultsForTest();
    expect(ExternalPlayer.current(), ExternalPlayer.off);
    MiruSettings.seedDefaultsForTest({SettingKey.videoPlayer: 'gone'});
    expect(ExternalPlayer.current(), ExternalPlayer.off);
  });
}
