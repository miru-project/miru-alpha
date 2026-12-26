import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_radios_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Backend transports. The config file is the store ([Core.setTransport]):
/// the choice must reach the core's own boot config, not the settings DB.
const _transportChoices = [
  RadioTileEntry(
    value: 'abstract',
    title: 'settings.network.transport_abstract',
  ),
  RadioTileEntry(value: 'unix', title: 'settings.network.transport_unix'),
  RadioTileEntry(value: 'tcp', title: 'settings.network.transport_tcp'),
];

/// Which endpoint the client dials first while both are up.
const _priorityChoices = [
  RadioTileEntry(value: 'uds', title: 'settings.network.priority_uds'),
  RadioTileEntry(value: 'tcp', title: 'settings.network.priority_tcp'),
];

/// Core connection: live endpoints, then what to use at the next start.
class SettingNetwork extends HookWidget {
  const SettingNetwork({super.key, this.isMobileLayout = false});
  final bool isMobileLayout;

  @override
  Widget build(BuildContext context) {
    final transport = useState(Core.transport);
    final priority = useState(Core.transportPriority);
    // live method of the gRPC channel, not the one configured below
    final live = _transportChoices
        .where((e) => e.value == MiruGrpcClient.connectedVia)
        .firstOrNull;

    FTile address(String title, String value) => FTile(
      title: Text(title.i18n),
      details: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    return SettingsList(
      isMobileLayout: isMobileLayout,
      children: [
        SettingGroup(
          children: [
            address('settings.network.http_address', Core.httpAddress),
            address('settings.network.grpc_address', live?.title.i18n ?? '—'),
            SettingsRadiosTile.detailed(
              isMobileLayout: isMobileLayout,
              title: 'settings.network.transport',
              subtitle: 'settings.network.transport_information',
              value: transport.value,
              entry: _transportChoices,
              onChanged: (value) {
                transport.value = value;
                Core.setTransport(value);
              },
            ),
            SettingsRadiosTile.detailed(
              isMobileLayout: isMobileLayout,
              title: 'settings.network.priority',
              subtitle: 'settings.network.priority_information',
              value: priority.value,
              entry: _priorityChoices,
              onChanged: (value) {
                priority.value = value;
                Core.setTransport(transport.value, value);
              },
            ),
          ],
        ),
      ],
    );
  }
}
