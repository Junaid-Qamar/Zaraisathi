import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/cards/crop_card.dart';
import '../../widgets/cards/list_state.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class CropListView extends StatelessWidget {
  const CropListView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final viewModel = context.watch<CropViewModel>();
    final farms = context.watch<FarmViewModel>();
    final crops = viewModel.visibleCrops;

    return FarmerScaffold(
      title: text.crops,
      selected: 2,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.goNamed(AppRoutes.cropNew),
        icon: const Icon(Icons.add),
        label: Text(text.addCrop),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(text.activeCrops)),
                ButtonSegment(value: true, label: Text(text.history)),
              ],
              selected: {viewModel.showHistory},
              onSelectionChanged: (v) => viewModel.setShowHistory(v.first),
            ),
          ),
          Expanded(
            child: ListState(
              isLoading: viewModel.isLoading,
              hasError: viewModel.hasError,
              isEmpty: crops.isEmpty,
              emptyText: text.noCrops,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                children: [
                  for (final crop in crops)
                    CropCard(
                      crop: crop,
                      farmName: farms.byId(crop.farmId)?.name ?? '',
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
