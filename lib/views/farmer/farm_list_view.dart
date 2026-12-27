import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/farm_model.dart';
import '../../services/location/farm_location.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/cards/list_state.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class FarmListView extends StatefulWidget {
  const FarmListView({super.key});

  @override
  State<FarmListView> createState() => _FarmListViewState();
}

class _FarmListViewState extends State<FarmListView> {
  @override
  void initState() {
    super.initState();
    // The search box starts empty, so clear any earlier search.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FarmViewModel>().search('');
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final viewModel = context.watch<FarmViewModel>();
    final farms = viewModel.visibleFarms;

    return FarmerScaffold(
      title: text.farms,
      selected: 1,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.goNamed(AppRoutes.farmNew),
        icon: const Icon(Icons.add),
        label: Text(text.addFarm),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    labelText: text.searchFarms,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: viewModel.search,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<SoilType?>(
                  value: viewModel.soilFilter,
                  decoration: InputDecoration(labelText: text.soilType),
                  items: [
                    DropdownMenuItem(value: null, child: Text(text.all)),
                    for (final soil in SoilType.values)
                      DropdownMenuItem(
                          value: soil, child: Text(text.soilName(soil))),
                  ],
                  onChanged: viewModel.filterBySoil,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListState(
              isLoading: viewModel.isLoading,
              hasError: viewModel.hasError,
              isEmpty: farms.isEmpty,
              emptyText: text.noFarms,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                children: [
                  for (final farm in farms)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => context.goNamed(
                          AppRoutes.farmDetail,
                          pathParameters: {'farmId': farm.id},
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const FarmPhoto(FarmPhotos.aerial,
                                  width: 78, height: 78, radius: 12),
                              const SizedBox(width: 12),
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(farm.name,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${farm.village} · ${farm.area} ${text.unitName(farm.unit)}'),
                                  const SizedBox(height: 4),
                                  Text(text.soilName(farm.soil),
                                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  if (FarmCoordinates.fromValues(farm.latitude, farm.longitude) != null)
                                    Row(children: [
                                      Icon(Icons.location_on_outlined, size: 13, color: Theme.of(context).colorScheme.primary),
                                      const SizedBox(width: 3),
                                      Flexible(child: Text(text.locationSavedLabel, style: Theme.of(context).textTheme.labelSmall)),
                                    ]),
                                ],
                              )),
                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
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
