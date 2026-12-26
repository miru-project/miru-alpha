import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/setting/widget/proxy_store.dart';
import 'package:miru_alpha/ui/features/setting/widget/removable_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_toggle_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Desktop Proxy pane: switch, then the saved proxies, a click uses one.
class SettingProxy extends HookWidget {
  const SettingProxy({super.key});

  @override
  Widget build(BuildContext context) {
    final store = useProxyStore();
    return SettingsList(
      children: [
        SettingGroup(
          children: [
            SettingsToggleTile(
              title: 'settings.landing.use_proxy',
              subtitle: null,
              value: store.active,
              onChanged: store.setActive,
            ),
          ],
        ),
        SettingGroup(
          children: [
            for (final proxy in store.proxies)
              _tile(context, store, proxy, Uri.parse(proxy)),
            FTile(
              prefix: const Icon(FLucideIcons.plus),
              title: Text('settings.proxy.add_proxy'.i18n),
              onPress: () => showAddProxyDialog(context, store.add),
            ),
          ],
        ),
      ],
    );
  }

  RemovableTile _tile(
    BuildContext context,
    ProxyStore store,
    String proxy,
    Uri uri,
  ) => RemovableTile(
    key: ValueKey(proxy),
    title: '${uri.host}:${uri.port}',
    details: uri.scheme.toUpperCase(),
    selected: store.selected == proxy,
    onPress: () => store.select(proxy),
    onRemove: () => showRemoveProxiesDialog(
      context,
      count: 1,
      onRemove: () => store.remove({proxy}),
    ),
  );
}
