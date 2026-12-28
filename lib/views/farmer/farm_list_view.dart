import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/farm_model.dart';
import '../../services/location/farm_location.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class FarmListView extends StatefulWidget {
  const FarmListView({super.key});
  @override
  State<FarmListView> createState() => _FarmListViewState();
}

class _FarmListViewState extends State<FarmListView> {
  final _search = TextEditingController();
  SoilType? _soil;
  bool _unmapped = false;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final vm = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final area = NumberFormat.decimalPatternDigits(locale: Localizations.localeOf(context).toLanguageTag(), decimalDigits: 1);
    bool mapped(FarmModel f) => FarmCoordinates.fromValues(f.latitude, f.longitude) != null;
    final query = _search.text.trim().toLowerCase();
    final farms = vm.items.where((f) =>
      (_soil == null || f.soil == _soil) && (!_unmapped || !mapped(f)) &&
      '${f.name} ${f.village} ${f.district} ${f.province}'.toLowerCase().contains(query)).toList();
    final filtered = query.isNotEmpty || _soil != null || _unmapped;
    void clear() => setState(() { _search.clear(); _soil = null; _unmapped = false; });
    return FarmerScaffold(title: t.farms, selected: 1,
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), children: [
        Row(children: [
          Expanded(child: Text(t.farmPortfolio, style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(width: 8),
          FilledButton.icon(onPressed: () => context.goNamed(AppRoutes.farmNew),
            icon: const Icon(Icons.add, size: 18), label: Text(t.addFarm)),
        ]),
        const SizedBox(height: 12),
        if (!mobile) ...[
          WorkspaceHero(asset: FarmPhotos.aerial, title: t.farmPortfolio, subtitle: t.farmPortfolioIntro),
          const SizedBox(height: 14),
        ],
        if (!mobile && !vm.isLoading && !vm.hasError) WorkspaceGrid(minWidth: 100, children: [
          WorkspaceStat(icon: Icons.landscape_outlined, label: t.farms, value: number.format(vm.items.length)),
          WorkspaceStat(icon: Icons.square_foot, label: t.landArea,
            value: '${area.format(vm.items.fold(0.0, (sum, f) => sum + f.areaInAcres))} ${t.unitAcre}', tint: const Color(0xFFA36C24)),
          WorkspaceStat(icon: Icons.location_on_outlined, label: t.mappedFields,
            value: number.format(vm.items.where(mapped).length), tint: const Color(0xFF3679A0)),
        ]),
        const SizedBox(height: 14),
        Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(12), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceGrid(minWidth: 280, maxColumns: 2, children: [
              TextField(key: const ValueKey('farm-search'), controller: _search,
                decoration: InputDecoration(labelText: t.searchFields, prefixIcon: const Icon(Icons.search)),
                onChanged: (_) => setState(() {})),
              DropdownButtonFormField<SoilType>(key: ValueKey(_soil), value: _soil, isExpanded: true,
                decoration: InputDecoration(labelText: t.soilType),
                items: [DropdownMenuItem<SoilType>(value: null, child: Text(t.all)),
                  for (final soil in SoilType.values) DropdownMenuItem(value: soil, child: Text(t.soilName(soil)))],
                onChanged: (soil) => setState(() => _soil = soil)),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              FilterChip(label: Text(t.fieldsWithoutLocation), selected: _unmapped,
                onSelected: (v) => setState(() => _unmapped = v)),
              if (filtered) TextButton(onPressed: clear, child: Text(t.clearFilters)),
            ]),
          ],
        ))),
        const SizedBox(height: 12),
        if (vm.isLoading) const Center(child: CircularProgressIndicator())
        else if (vm.hasError) WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: t.errorUnknown)
        else if (farms.isEmpty) WorkspaceEmpty(icon: Icons.landscape_outlined,
          text: vm.items.isEmpty ? t.noFarms : t.noFilterResults,
          action: TextButton(onPressed: vm.items.isEmpty ? () => context.goNamed(AppRoutes.farmNew) : clear,
            child: Text(vm.items.isEmpty ? t.addFarm : t.clearFilters)))
        else WorkspaceGrid(minWidth: 285, children: [for (final f in farms) _FarmCard(farm: f, mapped: mapped(f),
          photo: crops.forFarm(f.id).isEmpty ? FarmPhotos.aerial : FarmPhotos.crop(crops.forFarm(f.id).first.type),
          cropCount: crops.isLoading || crops.hasError ? null : crops.forFarm(f.id).length)]),
      ]),
    );
  }
}

class _FarmCard extends StatelessWidget {
  const _FarmCard({required this.farm, required this.mapped, required this.photo, this.cropCount});
  final FarmModel farm;
  final bool mapped;
  final String photo;
  final int? cropCount;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(onTap: () => context.goNamed(AppRoutes.farmDetail, pathParameters: {'farmId': farm.id}),
          child: Padding(padding: const EdgeInsets.all(12), child: Row(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              FarmPhoto(photo, width: 86, height: 104, radius: 12),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(farm.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                Text('${farm.village} · ${farm.district}', style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Text('${farm.area} ${t.unitName(farm.unit)}', style: theme.textTheme.titleMedium),
                Text('${t.soilName(farm.soil)} · ${t.sourceName(farm.waterSource)}', style: theme.textTheme.bodySmall),
                if (cropCount != null) Text('$cropCount · ${t.crops}', style: theme.textTheme.bodySmall),
                const SizedBox(height: 5),
                Text(mapped ? t.mappedFields : t.locationNotSet,
                  style: theme.textTheme.labelMedium?.copyWith(color: mapped ? theme.colorScheme.primary : theme.colorScheme.error)),
              ])),
              const Icon(Icons.chevron_right),
            ],
          ))),
        const Divider(height: 1),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Wrap(spacing: 4, children: [
          TextButton.icon(onPressed: () => context.goNamed(AppRoutes.farmLocation, pathParameters: {'farmId': farm.id}),
            icon: const Icon(Icons.location_on_outlined), label: Text(t.farmLocation)),
          TextButton.icon(onPressed: () => context.goNamed(AppRoutes.waterIntelligence, queryParameters: {'farmId': farm.id}),
            icon: const Icon(Icons.cloud_outlined), label: Text(t.weatherForecast)),
        ])),
      ],
    ));
  }
}
