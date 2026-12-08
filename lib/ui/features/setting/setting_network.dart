import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/ui/features/setting/desktop_proxy_dialog.dart';
import 'package:miru_alpha/ui/features/setting/mobile_proxy_page.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The backend transport choices and their i18n labels. The config file is
/// the store — [Core.setTransport] writes it directly, because the setting
/// must reach the core's own boot config, not the gRPC settings DB.
const _transportChoices = <String, String>{
  'tcp': 'settings.network.transport_tcp',
  'unix': 'settings.network.transport_unix',
  'abstract': 'settings.network.transport_abstract',
};

/// Which endpoint the client dials first while both are up.
const _priorityChoices = <String, String>{
  'uds': 'settings.network.priority_uds',
  'tcp': 'settings.network.priority_tcp',
};

class SettingNetwork extends HookConsumerWidget {
  const SettingNetwork({super.key, this.isMobileLayout = false});
  final bool isMobileLayout;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActivateProxy = useState(
      MiruSettings.getSetting<bool>(SettingKey.proxyActivate) ?? false,
    );
    // Config-file state, mirrored for rebuilds. A transport switch needs a
    // core restart (the isolate boots once per process), so the write goes
    // to the config and the labels say so.
    final transport = useState(Core.transport);
    final priority = useState(Core.transportPriority);
    return ListView(
      // Same surface as General/Player/Log: under the settings scaffold's
      // header, so MiruListView's tab-page side/status-bar/bottom-nav
      // paddings would mis-indent the groups (measured x=20 vs x=12) and
      // park 190px of dead space at the end.
      padding: .fromLTRB(0, 0, 0, 40),
      children: [
        SettingGroup(
          isMobileLayout: isMobileLayout,
          title: 'settings.network.name',
          children: [
            SettingBaseTile(
              isMobileLayout: isMobileLayout,
              title: 'common.address'.i18n,
              child: Text(
                Core.host,
                style: TextStyle(fontWeight: .bold, letterSpacing: .5),
              ),
            ),
            SettingBaseTile(
              isMobileLayout: isMobileLayout,
              title: 'common.port'.i18n,
              child: Text(
                Core.port,
                style: TextStyle(letterSpacing: .5, fontWeight: .bold),
              ),
            ),
            // Mobile: an FSelect inside SettingBaseTile's details slot
            // crashes — Forui gives `details` an unbounded max width and the
            // Material InputDecorator underneath FSelect asserts on it. The
            // same shape every other mobile dropdown uses here is
            // FSelectMenuTile (Forui-native, formats its own details label).
            if (isMobileLayout)
              FSelectMenuTile<String>(
                selectControl: FMultiValueControl<String>.managedRadio(
                  initial: transport.value,
                  onChange: (value) {
                    final next = value.first;
                    if (next == transport.value) return;
                    transport.value = next;
                    Core.setTransport(next);
                  },
                ),
                menu: [
                  for (final entry in _transportChoices.entries)
                    FSelectTile(
                      title: Text(entry.value.i18n),
                      value: entry.key,
                    ),
                ],
                title: Text('settings.network.transport'.i18n),
                subtitle: Text('settings.network.transport_information'.i18n),
                detailsBuilder: (_, values, _) => Text(
                  values.map((v) => _transportChoices[v]?.i18n ?? v).join(', '),
                ),
              )
            else
              SettingBaseTile(
                title: 'settings.network.transport'.i18n,
                subtitle: 'settings.network.transport_information'.i18n,
                child: Row(
                  children: [
                    Text(
                      MiruGrpcClient.connectedVia.isEmpty
                          ? '—'
                          : MiruGrpcClient.connectedVia,
                      style: TextStyle(
                        fontWeight: .bold,
                        color: context.theme.colors.mutedForeground,
                      ),
                    ),
                    const Spacer(),
                    // Expanded: FSelect's InputDecorator asserts on an
                    // unbounded width, and a Row hands non-flex children
                    // exactly that. The slot is already width-bounded by
                    // SettingBaseTile, but the Row relays unbounded to its
                    // non-flex children.
                    Expanded(
                      child: FSelect<String>(
                        control: FSelectControl.managed(
                          initial: transport.value,
                          onChange: (value) {
                            if (value == null || value == transport.value) {
                              return;
                            }
                            transport.value = value;
                            Core.setTransport(value);
                          },
                        ),
                        items: {
                          for (final entry in _transportChoices.entries)
                            entry.value.i18n: entry.key,
                        },
                      ),
                    ),
                  ],
                ),
              ),
            // The UDS endpoint is HARDCODED (Core.udsBase) — not
            // configurable: a user-writable address invited frontend/backend
            // endpoint disagreement ("connection refused"). Nothing to show.

            // Same mobile/desktop split as the transport row above: FSelect
            // in a details slot crashes on mobile.
            if (isMobileLayout)
              FSelectMenuTile<String>(
                selectControl: FMultiValueControl<String>.managedRadio(
                  initial: priority.value,
                  onChange: (value) {
                    final next = value.first;
                    if (next == priority.value) return;
                    priority.value = next;
                    Core.setTransport(transport.value, next);
                  },
                ),
                menu: [
                  for (final entry in _priorityChoices.entries)
                    FSelectTile(
                      title: Text(entry.value.i18n),
                      value: entry.key,
                    ),
                ],
                title: Text('settings.network.priority'.i18n),
                subtitle: Text('settings.network.priority_information'.i18n),
                detailsBuilder: (_, values, _) => Text(
                  values.map((v) => _priorityChoices[v]?.i18n ?? v).join(', '),
                ),
              )
            else
              SettingBaseTile(
                title: 'settings.network.priority'.i18n,
                subtitle: 'settings.network.priority_information'.i18n,
                child: FSelect<String>(
                  control: FSelectControl.managed(
                    initial: priority.value,
                    onChange: (value) {
                      if (value == null || value == priority.value) return;
                      priority.value = value;
                      Core.setTransport(transport.value, value);
                    },
                  ),
                  items: {
                    for (final entry in _priorityChoices.entries)
                      entry.value.i18n: entry.key,
                  },
                ),
              ),
          ],
        ),
        if (!isMobileLayout)
          SettingGroup(
            isMobileLayout: isMobileLayout,
            title: 'settings.proxy.name',
            children: [
              SettingBaseTile(
                isMobileLayout: isMobileLayout,
                title: 'common.address'.i18n,
                child: Row(
                  children: [
                    Spacer(),
                    FButton(
                      onPress: () {
                        showMiruDialog(
                          context: context,
                          builder: (context, style, animation) =>
                              DesktopProxyDialog(
                                style: style,
                                animation: animation,
                              ),
                        );
                      },
                      child: Text('settings.proxy.select'.i18n),
                    ),
                    FSwitch(
                      value: isActivateProxy.value,
                      onChange: (value) {
                        isActivateProxy.value = value;
                        MiruSettings.setSetting(
                          SettingKey.proxyActivate,
                          value.toString(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          )
        else
          FTileGroup(
            label: Text('settings.proxy.name'.i18n),
            children: [
              FTile(
                title: Text('settings.proxy.name'.i18n),
                subtitle: Text('settings.proxy.information'.i18n),
                onPress: () {
                  Navigator.of(context)
                      .push(RouterUtil.createRoute(MobileProxyPage()));
                },
              ),
              FTile(
                title: Text('settings.proxy.enable'.i18n),
                suffix: FSwitch(
                  value: isActivateProxy.value,
                  onChange: (value) {
                    isActivateProxy.value = value;
                    MiruSettings.setSetting(
                      SettingKey.proxyActivate,
                      value.toString(),
                    );
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }
}
