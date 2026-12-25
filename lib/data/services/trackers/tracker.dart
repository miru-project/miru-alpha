import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;

/// One tracking service. The tracking page only knows this class: a new
/// service is one subclass and one line in `trackersProvider`.
///
/// [Ref]s passed in belong to the provider being built, so watching inside
/// keeps it up to date.
abstract class Tracker {
  const Tracker();

  /// Saved in settings; never change it.
  String get id;
  String get name;

  /// Its kind in the database.
  proto.TrackerProvider get provider;
  Widget logo({required double size, required Color color});

  /// In tab order; the first is the default.
  List<TrackingMedia> get media;

  /// False until the user adds an API key in Settings.
  bool get ready => true;

  /// The page where the user approves Miru. It ends at the core, which saves
  /// the login; [account] then answers.
  Future<Uri> loginPage();

  /// Null = signed out. Throws when it couldn't ask (offline).
  Future<DomainTrackingAccount?> account(Ref ref);

  /// Makes the next [account] ask again.
  void forgetAccount(Ref ref) {}

  Future<void> logout(Ref ref);

  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  );

  /// Makes the next [lists] ask again.
  void forgetLists(Ref ref, TrackingMedia media) {}

  Uri webPage(DomainTrackingEntry entry);

  /// Lists a title can be put on or taken off from its menu.
  Set<TrackingList> get editableLists => const {};

  Future<void> setOnList(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) => throw UnsupportedError('$id has no editable lists');

  /// Smallest difference between two scores, in tenths.
  int get scoreStep => 1;

  /// Where one title stands on the [editableLists].
  Future<TitleLists> listsOf(
    DomainTrackingAccount account,
    TrackingMedia media,
    int mediaId,
  ) => throw UnsupportedError('$id has no editable lists');

  /// Whether [edit] opens a progress editor.
  bool get canEdit => false;

  /// True when something was saved.
  Future<bool> edit(BuildContext context, DomainTrackingEntry entry) async =>
      false;
}
