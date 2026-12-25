import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/ui/core/index.dart';

class MobileProxyPage extends HookWidget {
  const MobileProxyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final selectType = useState('http');
    final inputLink = useState('');
    final proxyList = useState(
      MiruSettings.getSetting<Set<String>>(SettingKey.proxyList) ?? {},
    );
    final isDelete = useState(false);
    final selectedProxy = useState<String>(
      MiruSettings.getSetting<String>(SettingKey.proxy) ?? '',
    );
    final selectToRemove = useState<Set<String>>({});
    final active = useState(
      MiruSettings.getSetting<bool>(SettingKey.proxyActivate) ?? false,
    );
    void addProxy() {
      showMiruDialog(
        context: context,
        builder: (context, style, animation) => MiruDialog(
          style: style,
          animation: animation,
          title: Text('settings.proxy.add_proxy'.i18n),
          body: Form(
            child: Column(
              mainAxisSize: .min,
              children: [
                SizedBox(height: 10),
                FSelect<String>(
                  label: Text('common.type'.i18n),
                  control: .managed(
                    toggleable: true,
                    onChange: (value) {
                      selectType.value = value ?? '';
                    },
                    initial: selectType.value,
                  ),
                  enabled: true,
                  contentScrollHandles: true,
                  items: const {
                    'HTTP': 'http',
                    'HTTPS': 'https',
                    'SOCKS5': 'socks5',
                    'SOCKS4': 'socks4',
                  },
                ),
                SizedBox(height: 10),
                FTextField(
                  label: Text('common.url'.i18n),
                  clearable: (value) => value.text.isNotEmpty,
                  hint: '127.0.0.1:3000',
                  control: .managed(
                    onChange: (value) {
                      inputLink.value = value.text;
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            FButton(
              size: .sm,
              child: Text('common.continue_text'.i18n),
              onPress: () {
                final address = inputLink.value.trim();
                final link = Uri.tryParse('${selectType.value}://$address');
                if (link == null || link.host.isEmpty) return;
                proxyList.value = {...proxyList.value, link.toString()};
                MiruSettings.setSetting(SettingKey.proxyList, proxyList.value);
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

    return MiruScaffold.mobile(
      resizeToAvoidBottomInset: false,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetNested.back(
            title: 'settings.landing.proxy'.i18n,
            suffix: Row(
              children: [
                FButton.icon(
                  variant: .ghost,
                  onPress: addProxy,
                  child: Icon(FLucideIcons.plus, size: 24),
                ),
                FButton.icon(
                  variant: isDelete.value ? .destructive : .ghost,
                  onPress: proxyList.value.isEmpty
                      ? null
                      : () {
                          if (!isDelete.value) {
                            isDelete.value = true;
                            return;
                          }
                          isDelete.value = false;
                          if (selectToRemove.value.isEmpty) return;
                          showMiruDialog(
                            context: context,
                            builder: (context, style, animation) => MiruDialog(
                              style: style,
                              animation: animation,
                              title: Text(
                                'settings.proxy.remove_proxy_count'.fill({
                                  "count": selectToRemove.value.length
                                      .toString(),
                                }),
                              ),
                              actions: [
                                FButton(
                                  size: .sm,
                                  child: Text('common.continue_text'.i18n),
                                  onPress: () {
                                    proxyList.value = proxyList.value
                                        .difference(selectToRemove.value);
                                    MiruSettings.setSetting(
                                      SettingKey.proxyList,
                                      proxyList.value,
                                    );
                                    if (selectToRemove.value.contains(
                                      selectedProxy.value,
                                    )) {
                                      selectedProxy.value = '';
                                      MiruSettings.setSettingSync(
                                        SettingKey.proxy,
                                        '',
                                      );
                                    }
                                    selectToRemove.value = {};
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
                        },
                  child: Icon(FLucideIcons.trash, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          FTileGroup(
            children: [
              SettingsToggleTile(
                isMobileLayout: true,
                title: 'settings.landing.use_proxy',
                subtitle: null,
                value: active.value,
                onChanged: (value) {
                  active.value = value;
                  MiruSettings.setSettingSync(
                    SettingKey.proxyActivate,
                    '$value',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (proxyList.value.isNotEmpty) ...[
            if (isDelete.value)
              FSelectTileGroup<String>.builder(
                control: .managed(
                  onChange: (value) {
                    selectToRemove.value = value;
                  },
                  initial: selectToRemove.value,
                ),
                tileBuilder: (context, index) {
                  final proxy = proxyList.value.elementAt(index);
                  final uri = Uri.parse(proxy);
                  return FSelectTile.tile(
                    checkedIcon: Icon(FLucideIcons.trash),
                    value: proxy,
                    title: Text(uri.host),
                    subtitle: Text('${'common.port'.i18n} : ${uri.port}'),
                    suffix: Text(uri.scheme.toUpperCase()),
                  );
                },
                count: proxyList.value.length,
              )
            else
              FSelectTileGroup<String>.builder(
                control: .managedRadio(
                  onChange: (value) {
                    if (isDelete.value) {
                      proxyList.value = {
                        ...proxyList.value,
                        value.firstOrNull ?? '',
                      };
                      MiruSettings.setSetting(
                        SettingKey.proxyList,
                        proxyList.value,
                      );
                      return;
                    }
                    selectedProxy.value = value.firstOrNull ?? '';
                    MiruSettings.setSettingSync(
                      SettingKey.proxy,
                      selectedProxy.value,
                    );
                  },
                  initial: selectedProxy.value,
                ),
                tileBuilder: (context, index) {
                  final proxy = proxyList.value.elementAt(index);
                  final uri = Uri.parse(proxy);
                  return FSelectTile.tile(
                    value: proxy,
                    title: Text(uri.host),
                    subtitle: Text('${'common.port'.i18n} : ${uri.port}'),
                    suffix: selectToRemove.value.contains(proxy)
                        ? Icon(FLucideIcons.trash)
                        : Text(uri.scheme.toUpperCase()),
                  );
                },
                count: proxyList.value.length,
              ),
          ] else
            FTileGroup(
              children: [
                FTile(
                  prefix: const Icon(FLucideIcons.plus),
                  title: Text('settings.proxy.add_proxy'.i18n),
                  onPress: addProxy,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
