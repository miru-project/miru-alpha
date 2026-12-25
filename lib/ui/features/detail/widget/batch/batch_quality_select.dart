import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Upper limit for every video of a batch; '' = the best there is.
class BatchQualitySelect extends StatelessWidget {
  const BatchQualitySelect({
    super.key,
    required this.value,
    required this.onChange,
  });

  final String value;
  final ValueChanged<String> onChange;

  @override
  Widget build(BuildContext context) => FSelect<String>(
    control: .lifted(
      value: value,
      onChange: (v) {
        if (v != null) onChange(v);
      },
    ),
    items: {
      'detail.batch_quality_best'.i18n: '',
      // a remembered rung may be off the usual list
      for (final q in {...downloadQualityOptions, if (value.isNotEmpty) value})
        'detail.batch_quality_max'.i18n.fill({'quality': q}): q,
    },
  );
}
