import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/setting/widget/proxy_store.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/index.dart';

class MobileProxyPage extends HookWidget {
  const MobileProxyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = useProxyStore();
    final isDelete = useState(false);
    final selectToRemove = useState<Set<String>>({});
    void addProxy() => showAddProxyDialog(context, store.add);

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
                  onPress: store.proxies.isEmpty
                      ? null
                      : () {
                          if (!isDelete.value) {
                            isDelete.value = true;
                            return;
                          }
                          isDelete.value = false;
                          if (selectToRemove.value.isEmpty) return;
                          showRemoveProxiesDialog(
                            context,
                            count: selectToRemove.value.length,
                            onRemove: () {
                              store.remove(selectToRemove.value);
                              selectToRemove.value = {};
                            },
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
                value: store.active,
                onChanged: store.setActive,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (store.proxies.isNotEmpty) ...[
            if (isDelete.value)
              FSelectTileGroup<String>.builder(
                control: .managed(
                  onChange: (value) {
                    selectToRemove.value = value;
                  },
                  initial: selectToRemove.value,
                ),
                tileBuilder: (context, index) {
                  final proxy = store.proxies.elementAt(index);
                  final uri = Uri.parse(proxy);
                  return FSelectTile.tile(
                    checkedIcon: Icon(FLucideIcons.trash),
                    value: proxy,
                    title: Text(uri.host),
                    subtitle: Text('${'common.port'.i18n} : ${uri.port}'),
                    suffix: Text(uri.scheme.toUpperCase()),
                  );
                },
                count: store.proxies.length,
              )
            else
              FSelectTileGroup<String>.builder(
                control: .managedRadio(
                  onChange: (value) => store.select(value.firstOrNull ?? ''),
                  initial: store.selected,
                ),
                tileBuilder: (context, index) {
                  final proxy = store.proxies.elementAt(index);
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
                count: store.proxies.length,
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
