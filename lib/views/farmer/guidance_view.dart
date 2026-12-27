import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../widgets/navigation/farmer_scaffold.dart';
import '../shared/content_list.dart';

class GuidanceView extends StatelessWidget {
  const GuidanceView({super.key});

  @override
  Widget build(BuildContext context) => FarmerScaffold(
        title: AppLocalizations.of(context).guidance,
        selected: null,
        body: const ContentList(collection: 'announcements'),
      );
}
