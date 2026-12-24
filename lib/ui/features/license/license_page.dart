import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

class MiruLicensePage extends StatefulWidget {
  const MiruLicensePage({super.key});

  @override
  State<MiruLicensePage> createState() => _MiruLicensePageState();
}

class _MiruLicensePageState extends State<MiruLicensePage> {
  late final Future<List<LicenseEntry>> _licensesFuture;

  @override
  void initState() {
    super.initState();
    _licensesFuture = LicenseRegistry.licenses.toList();
  }

  @override
  Widget build(BuildContext context) {
    return MiruScaffold.mobile(
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetNested.back(title: 'common.licenses'.i18n),
        ),
      ],
      body: FutureBuilder<List<LicenseEntry>>(
        future: _licensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: FCircularProgress());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('${'common.error'.i18n}: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('common.no_licenses_found'.i18n));
          }

          final licenses = snapshot.data!;
          final Map<String, List<LicenseParagraph>> packageLicenses = {};

          for (final entry in licenses) {
            for (final package in entry.packages) {
              if (!packageLicenses.containsKey(package)) {
                packageLicenses[package] = [];
              }
              packageLicenses[package]!.addAll(entry.paragraphs);
            }
          }

          final sortedPackages = packageLicenses.keys.toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

          return FTileGroup.builder(
            count: sortedPackages.length,
            tileBuilder: (context, index) {
              final packageName = sortedPackages[index];
              final paragraphs = packageLicenses[packageName]!;

              return FTile(
                title: Text(packageName),
                subtitle: Text(
                  '${paragraphs.length} ${'common.paragraphs'.i18n}',
                ),
                onPress: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _LicenseDetailPage(
                        packageName: packageName,
                        paragraphs: paragraphs,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _LicenseDetailPage extends StatelessWidget {
  final String packageName;
  final List<LicenseParagraph> paragraphs;

  const _LicenseDetailPage({
    required this.packageName,
    required this.paragraphs,
  });

  @override
  Widget build(BuildContext context) {
    return MiruScaffold.mobile(
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetNested.back(title: packageName),
        ),
      ],
      slivers: [
        SliverPadding(
          // Mobile: the scaffold already pads.
          padding: EdgeInsets.symmetric(
            horizontal: DeviceUtil.isMobileLayout(context) ? 0 : 16,
            vertical: 16,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final paragraph = paragraphs[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: 12,
                  left: paragraph.indent == LicenseParagraph.centeredIndent
                      ? 0
                      : paragraph.indent * 16.0,
                ),
                child: Text(
                  paragraph.text,
                  textAlign: paragraph.indent == LicenseParagraph.centeredIndent
                      ? TextAlign.center
                      : TextAlign.left,
                ),
              );
            }, childCount: paragraphs.length),
          ),
        ),
      ],
    );
  }
}
