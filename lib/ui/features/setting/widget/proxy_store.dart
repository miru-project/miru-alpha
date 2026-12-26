import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';

/// Saved proxies, the one in use and the switch; each change is stored.
class ProxyStore {
  const ProxyStore._(this._proxies, this._selected, this._active);

  final ValueNotifier<Set<String>> _proxies;
  final ValueNotifier<String> _selected;
  final ValueNotifier<bool> _active;

  Set<String> get proxies => _proxies.value;
  String get selected => _selected.value;
  bool get active => _active.value;

  void setActive(bool value) {
    _active.value = value;
    MiruSettings.setSettingSync(SettingKey.proxyActivate, '$value');
  }

  void select(String proxy) {
    _selected.value = proxy;
    MiruSettings.setSettingSync(SettingKey.proxy, proxy);
  }

  void add(String proxy) => _save({...proxies, proxy});

  void remove(Set<String> gone) {
    _save(proxies.difference(gone));
    if (gone.contains(selected)) select('');
  }

  void _save(Set<String> next) {
    _proxies.value = next;
    MiruSettings.setSetting(SettingKey.proxyList, next);
  }
}

ProxyStore useProxyStore() => ProxyStore._(
  useState(MiruSettings.getSetting<Set<String>>(SettingKey.proxyList) ?? {}),
  useState(MiruSettings.getSetting<String>(SettingKey.proxy) ?? ''),
  useState(MiruSettings.getSetting<bool>(SettingKey.proxyActivate) ?? false),
);

const _schemes = {
  'HTTP': 'http',
  'HTTPS': 'https',
  'SOCKS5': 'socks5',
  'SOCKS4': 'socks4',
};

/// Type + address form; [onAdd] gets the whole url.
void showAddProxyDialog(BuildContext context, ValueChanged<String> onAdd) {
  var scheme = 'http';
  var address = '';
  showMiruDialog(
    context: context,
    builder: (context, style, animation) => MiruDialog(
      style: style,
      animation: animation,
      title: Text('settings.proxy.add_proxy'.i18n),
      body: Column(
        mainAxisSize: .min,
        children: [
          const SizedBox(height: 10),
          FSelect<String>(
            label: Text('common.type'.i18n),
            control: .managed(
              initial: scheme,
              onChange: (value) => scheme = value ?? scheme,
            ),
            contentScrollHandles: true,
            items: _schemes,
          ),
          const SizedBox(height: 10),
          FTextField(
            label: Text('common.url'.i18n),
            clearable: (value) => value.text.isNotEmpty,
            hint: '127.0.0.1:3000',
            control: .managed(onChange: (value) => address = value.text),
          ),
        ],
      ),
      actions: [
        FButton(
          size: .sm,
          child: Text('common.add'.i18n),
          onPress: () {
            final link = Uri.tryParse('$scheme://${address.trim()}');
            if (link == null || link.host.isEmpty) return;
            onAdd('$link');
            Navigator.of(context).pop();
          },
        ),
        FButton(
          size: .sm,
          variant: .outline,
          child: Text('common.cancel'.i18n),
          onPress: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

void showRemoveProxiesDialog(
  BuildContext context, {
  required int count,
  required VoidCallback onRemove,
}) => showMiruDialog(
  context: context,
  builder: (context, style, animation) => MiruDialog(
    style: style,
    animation: animation,
    title: Text('settings.proxy.remove_proxy_count'.fill({'count': '$count'})),
    actions: [
      FButton(
        size: .sm,
        variant: .destructive,
        child: Text('common.remove'.i18n),
        onPress: () {
          onRemove();
          Navigator.of(context).pop();
        },
      ),
      FButton(
        size: .sm,
        variant: .outline,
        child: Text('common.cancel'.i18n),
        onPress: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);
