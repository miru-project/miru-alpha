import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/preferred_resolution.dart';
import 'package:miru_alpha/utils/watch/video_upscale.dart';

void main() {
  const sd = Size(848, 480);
  const hd = Size(1280, 720);
  const fhd = Size(1920, 1080);
  const uhd = Size(3840, 2160);

  UpscalePlan? plan(
    Size video,
    String resolution, {
    Size on = fhd,
    bool rotates = false,
  }) => VideoUpscale.plan(video, on, resolution: resolution, rotates: rotates);

  test('none: lines recovered at the size of the video', () {
    expect(plan(hd, 'none'), (size: hd, doublings: 0));
    expect(plan(fhd, 'none', on: uhd), (size: fhd, doublings: 0));
  });

  test('auto: as large as the screen shows it', () {
    expect(plan(hd, 'auto'), (size: fhd, doublings: 1));
    expect(plan(fhd, 'auto'), (size: fhd, doublings: 0));
    expect(plan(hd, 'auto', on: uhd), (size: uhd, doublings: 2));
    // the narrower side decides
    expect(plan(fhd, 'auto', on: const Size(2880, 1800)), (
      size: const Size(2880, 1620),
      doublings: 1,
    ));
  });

  test('a resolution: upscaled to it whatever the screen', () {
    expect(plan(fhd, '1440'), (size: const Size(2560, 1440), doublings: 1));
    expect(plan(fhd, '2160'), (size: uhd, doublings: 1));
    expect(plan(sd, '720')?.size.height, 720);
    expect(plan(sd, '2160')?.doublings, 2);
    // bars cut off: still 1080p
    expect(plan(const Size(1920, 800), '1080')?.doublings, 0);
  });

  test('a resolution below the video never shrinks it', () {
    expect(plan(fhd, '720'), (size: fhd, doublings: 0));
  });

  test('sharper than the screen, or not open yet: nothing', () {
    expect(plan(uhd, 'none'), isNull);
    expect(plan(Size.zero, 'auto'), isNull);
  });

  test('a phone held upright counts as turned', () {
    const upright = Size(1220, 2712);
    expect(plan(hd, 'auto', on: upright)?.doublings, 0);
    expect(plan(hd, 'auto', on: upright, rotates: true), (
      size: const Size(2169, 1220),
      doublings: 1,
    ));
  });

  test('off and none by default, unknown values too', () {
    MiruSettings.seedDefaultsForTest();
    expect(VideoUpscale.current(), VideoUpscale.off);
    expect(PreferredResolution.current, PreferredResolution.none);
    MiruSettings.seedDefaultsForTest({
      SettingKey.playerUpscale: 'heavy',
      SettingKey.playerResolution: '1440',
    });
    expect(VideoUpscale.current(), VideoUpscale.heavy);
    expect(PreferredResolution.current, '1440');
    MiruSettings.seedDefaultsForTest({
      SettingKey.playerUpscale: '?',
      SettingKey.playerResolution: '?',
    });
    expect(VideoUpscale.current(), VideoUpscale.off);
    expect(PreferredResolution.current, PreferredResolution.none);
  });

  test('every load has its files', () {
    expect(VideoUpscale.off.assets(2), isEmpty);
    for (final u in VideoUpscale.values.skip(1)) {
      for (final doublings in [0, 1, 2]) {
        final assets = u.assets(doublings);
        expect(assets, hasLength(1 + doublings));
        for (final asset in assets) {
          expect(File(asset).existsSync(), isTrue, reason: asset);
        }
      }
    }
  });
}
