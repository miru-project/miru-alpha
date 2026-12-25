import 'package:flutter/foundation.dart';

/// What the episode list shows: a kind of episode, or a stretch of the story.
enum EpisodeKind { unseen, downloaded }

@immutable
class EpisodeFilter {
  const EpisodeFilter.kind(EpisodeKind this.kind) : range = null;
  const EpisodeFilter.range(int this.range) : kind = null;

  /// Everything.
  static const none = EpisodeFilter._();
  const EpisodeFilter._() : kind = null, range = null;

  final EpisodeKind? kind;

  /// Which [size] of episodes, from 0.
  final int? range;

  static const size = 100;

  /// Lists longer than [size] come in ranges.
  static int ranges(int count) => count <= size ? 0 : (count / size).ceil();

  @override
  bool operator ==(Object other) =>
      other is EpisodeFilter && other.kind == kind && other.range == range;

  @override
  int get hashCode => Object.hash(kind, range);
}
