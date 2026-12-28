import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/crop_model.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/cards/crop_card.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class CropListView extends StatefulWidget {
  const CropListView({super.key});
  @override
  State<CropListView> createState() => _CropListViewState();
}

class _CropListViewState extends State<CropListView> {
  String _query = '';
  String? _farmId;
  final _search = TextEditingController();
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final vm = context.watch<CropViewModel>();
    final farms = context.watch<FarmViewModel>();
    final selected = farms.byId(_farmId ?? '')?.id;
    final crops = vm.visibleCrops.where((c) => (selected == null || c.farmId == selected) &&
      '${t.cropTitle(c)} ${farms.byId(c.farmId)?.name ?? ""} ${t.stageName(c.stage)}'.toLowerCase()
        .contains(_query.trim().toLowerCase())).toList();
    void reset() => setState(() { _query = ''; _search.clear(); _farmId = null; });
    return FarmerScaffold(title: t.crops, selected: 2,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.goNamed(AppRoutes.cropNew),
        icon: const Icon(Icons.add), label: Text(t.addCrop)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), children: [
        if (mobile) Text(t.cropPortfolio, style: Theme.of(context).textTheme.headlineSmall)
        else WorkspaceHero(asset: FarmPhotos.crop(CropType.wheat), title: t.cropPortfolio, subtitle: t.cropPortfolioIntro),
        const SizedBox(height: 12),
        SegmentedButton<bool>(segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.grass), label: Text(t.activeCrops)),
          ButtonSegment(value: true, icon: const Icon(Icons.history), label: Text(t.history)),
        ], selected: {vm.showHistory}, onSelectionChanged: (v) => vm.setShowHistory(v.first)),
        const SizedBox(height: 12),
        WorkspaceGrid(minWidth: 270, maxColumns: 2, children: [
          TextField(key: const ValueKey('crop-search'), controller: _search,
            decoration: InputDecoration(labelText: t.searchCrops, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _query = v)),
          DropdownButtonFormField<String>(key: ValueKey(selected), isExpanded: true, value: selected,
            decoration: InputDecoration(labelText: t.farmName),
            items: [DropdownMenuItem<String>(value: null, child: Text(t.all)),
              for (final farm in farms.items) DropdownMenuItem(value: farm.id, child: Text(farm.name, overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _farmId = v)),
        ]),
        if (_query.isNotEmpty || selected != null)
          Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: reset, child: Text(t.clearFilters))),
        const SizedBox(height: 12),
        if (vm.isLoading || farms.isLoading) const Center(child: CircularProgressIndicator())
        else if (vm.hasError || farms.hasError) WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: t.errorUnknown)
        else if (crops.isEmpty) WorkspaceEmpty(icon: Icons.grass,
          text: vm.visibleCrops.isEmpty ? t.noCrops : t.noFilterResults,
          action: vm.visibleCrops.isNotEmpty ? TextButton(onPressed: reset, child: Text(t.clearFilters))
            : vm.showHistory ? null : TextButton(onPressed: () => context.goNamed(AppRoutes.cropNew), child: Text(t.addCrop)))
        else WorkspaceGrid(children: [for (final c in crops) CropCard(crop: c, farmName: farms.byId(c.farmId)?.name ?? '', featured: !mobile)]),
      ]),
    );
  }
}
