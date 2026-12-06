import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Rebuilds any widget watching it whenever [MiruSettings.setSettingSync]
/// persists a value. MiruSettings is a static map with no listeners, so a
/// read-only surface (a settings pane re-reading values in build, a summary
/// line elsewhere) has no way to see a write — this counter is that
/// notification channel. Watch it at the top of the pane's build.
final settingsRevisionProvider = NotifierProvider<SettingsRevision, int>(
  SettingsRevision.new,
);

/// Listens to [MiruSettings.revision] for as long as the provider is alive
/// and re-emits its count, fanning one static ValueNotifier out to every
/// Riverpod watcher.
class SettingsRevision extends Notifier<int> {
  VoidCallback? _unlisten;

  @override
  int build() {
    _unlisten?.call();
    void listener() {
      if (state != MiruSettings.revision.value) {
        state = MiruSettings.revision.value;
      }
    }

    MiruSettings.revision.addListener(listener);
    _unlisten = () => MiruSettings.revision.removeListener(listener);
    ref.onDispose(() => _unlisten?.call());
    return MiruSettings.revision.value;
  }
}
