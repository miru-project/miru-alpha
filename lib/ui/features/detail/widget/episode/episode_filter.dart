/// What the episode list is narrowed to; null shows everything.
enum EpisodeKind { unseen, downloaded }

/// The stretches a long list is divided into. Places to jump to and a sign of
/// where one is, never a cut: the list scrolls on from one to the next.
abstract final class EpisodeRange {
  static const size = 100;

  /// Lists longer than [size] have ranges.
  static int count(int episodes) =>
      episodes <= size ? 0 : (episodes / size).ceil();

  /// The range of the episode at [place] in the story, from 0.
  static int of(int place) => place ~/ size;
}
