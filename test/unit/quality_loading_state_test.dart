import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The resolution pane branches on `qualityLoading`:
///   loading + empty map  -> spinner row
///   not loading + empty  -> "No quality options"
///   non-empty map        -> the ladder
/// These tests pin the state transitions that select between those branches,
/// so the pane cannot silently fall back to "No quality options" while a V1
/// ladder fetch is still in flight.
void main() {
  // Settings are read synchronously during build (repo convention).
  setUpAll(MiruSettings.seedDefaultsForTest);

  group('qualityLoading transitions', () {
    test('defaults to false: a V2 stream arrives with its ladder ready', () {
      final state = VideoPlayerTickState();
      expect(state.qualityLoading, isFalse);
      expect(state.qualityMap, isEmpty);
    });

    test('copyWith sets the flag while the ladder is in flight', () {
      final state = VideoPlayerTickState();
      final loading = state.copyWith(qualityLoading: true);
      expect(loading.qualityLoading, isTrue);
      expect(loading.qualityMap, isEmpty);
    });

    test('the ladder landing clears the flag in the same update', () {
      final state = VideoPlayerTickState(qualityLoading: true);
      final loaded = state.copyWith(
        qualityMap: const {'1080p': 'v/1080', '720p': 'v/720'},
        qualityLoading: false,
      );
      expect(loaded.qualityLoading, isFalse);
      expect(loaded.qualityMap.length, 2);
    });

    test('a failed fetch clears the flag without inventing a ladder', () {
      // The catchError path: the player keeps playing, the pane must not spin
      // forever, and no phantom quality is added.
      final state = VideoPlayerTickState(qualityLoading: true);
      final failed = state.copyWith(qualityLoading: false);
      expect(failed.qualityLoading, isFalse);
      expect(failed.qualityMap, isEmpty);
    });

    test('an explicit false does not clobber a populated ladder', () {
      final state = VideoPlayerTickState(
        qualityMap: {'1080p': 'v/1080'},
        qualityLoading: true,
      );
      final loaded = state.copyWith(qualityLoading: false);
      expect(loaded.qualityMap.length, 1);
    });
  });
}
