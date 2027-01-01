import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;

class WatchResult {
  final dynamic data;
  final pb_extension.ExtensionWatch? v2watch;

  /// The mirror of [v2watch] that [data] came from. V2 only: V1 has none.
  final String? mirrorUrl;

  WatchResult({required this.data, this.v2watch, this.mirrorUrl});
}
