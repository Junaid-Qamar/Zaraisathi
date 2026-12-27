import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../models/crop_model.dart';
import '../../models/farm_model.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';

/// Adds a crop, or edits one when [cropId] is given.
class CropFormView extends StatelessWidget {
  const CropFormView({super.key, this.cropId, this.farmId});

  final String? cropId;

  /// Farm selected in advance when adding from a farm page.
  final String? farmId;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final crop = cropId == null ? null : crops.byId(cropId!);

    final String? problem;
    if (farms.isLoading || crops.isLoading) {
      problem = '';
    } else if (cropId != null && crop == null) {
      problem = text.notFound;
    } else if (farms.items.isEmpty) {
      problem = text.addFarmFirst;
    } else {
      problem = null;
    }

    if (problem == null) {
      return _CropForm(crop: crop, farms: farms.items, farmId: farmId);
    }
    return FormPage(
      title: text.crops,
      children: [
        if (problem.isEmpty)
          const Center(child: CircularProgressIndicator())
        else ...[
          Text(problem, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.goNamed(AppRoutes.farmNew),
            child: Text(text.addFarm),
          ),
        ],
      ],
    );
  }
}

class _CropForm extends StatefulWidget {
  const _CropForm({this.crop, required this.farms, this.farmId});

  final CropModel? crop;
  final List<FarmModel> farms;
  final String? farmId;

  @override
  State<_CropForm> createState() => _CropFormState();
}

class _CropFormState extends State<_CropForm> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.crop;
  late final _name = TextEditingController(text: _old?.customName);
  late final _area = TextEditingController(text: _old?.area.toString());
  late final _needs = TextEditingController(text: _old?.irrigationNeeds);
  late final _notes = TextEditingController(text: _old?.notes);
  late String _farmId = _initialFarm();
  late CropType _type = _old?.type ?? CropType.wheat;
  late GrowthStage _stage = _old?.stage ?? GrowthStage.sowing;
  late DateTime _planted = _old?.plantingDate ?? DateTime.now();
  late DateTime _harvest =
      _old?.harvestDate ?? DateTime.now().add(const Duration(days: 120));

  String _initialFarm() {
    final wanted = _old?.farmId ?? widget.farmId;
    final exists = widget.farms.any((farm) => farm.id == wanted);
    return exists ? wanted! : widget.farms.first.id;
  }

  FarmModel get _farm => widget.farms.firstWhere(
        (farm) => farm.id == _farmId,
        orElse: () => widget.farms.first,
      );

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _needs.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate(DateTime current, void Function(DateTime) set) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => set(picked));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!_harvest.isAfter(_planted)) {
      messenger.showSnackBar(SnackBar(content: Text(text.errorHarvestDate)));
      return;
    }
    final viewModel = context.read<CropViewModel>();
    final router = GoRouter.of(context);
    final history = {...?_old?.stageDates};
    history.putIfAbsent(_stage, DateTime.now);

    final ok = await viewModel.save(CropModel(
      id: _old?.id ?? '',
      userId: viewModel.userId,
      farmId: _farmId,
      type: _type,
      customName: _name.text.trim(),
      area: double.parse(_area.text.trim()),
      plantingDate: _planted,
      harvestDate: _harvest,
      stage: _stage,
      // Forget later stages if the stage was corrected backwards.
      stageDates: history..removeWhere((s, _) => s.index > _stage.index),
      irrigationNeeds: _needs.text.trim(),
      notes: _notes.text.trim(),
    ));
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? text.saved : text.errorUnknown)),
    );
    if (ok) router.goNamed(AppRoutes.crops);
  }

  Widget _dateTile(String label, DateTime date, void Function(DateTime) set) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(formatDate(date)),
      trailing: const Icon(Icons.calendar_today),
      onTap: () => _pickDate(date, set),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final saving = context.watch<CropViewModel>().isSaving;
    const gap = SizedBox(height: 12);

    return FormPage(
      title: _old == null ? text.addCrop : text.edit,
      formKey: _formKey,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _farmId,
          decoration: InputDecoration(labelText: text.farmName),
          items: [
            for (final farm in widget.farms)
              DropdownMenuItem(value: farm.id, child: Text(farm.name)),
          ],
          onChanged: (id) => setState(() => _farmId = id ?? _farmId),
        ),
        gap,
        DropdownButtonFormField<CropType>(
          initialValue: _type,
          decoration: InputDecoration(labelText: text.cropLabel),
          items: [
            for (final type in CropType.values)
              DropdownMenuItem(value: type, child: Text(text.cropName(type))),
          ],
          onChanged: (type) => _type = type ?? _type,
        ),
        gap,
        AppTextField(
          controller: _name,
          label: text.customName,
          validator: (_) => null,
        ),
        // The crop cannot be larger than its farm.
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: _area,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText:
                  '${text.cultivatedArea} (${text.unitName(_farm.unit)})',
              errorMaxLines: 2,
            ),
            validator: (value) =>
                text.validation(Validators.cropArea(value, _farm.area)),
          ),
        ),
        DropdownButtonFormField<GrowthStage>(
          initialValue: _stage,
          decoration: InputDecoration(labelText: text.growthStage),
          items: [
            for (final stage in GrowthStage.values)
              DropdownMenuItem(
                  value: stage, child: Text(text.stageName(stage))),
          ],
          onChanged: (stage) => _stage = stage ?? _stage,
        ),
        _dateTile(text.plantingDate, _planted, (d) => _planted = d),
        _dateTile(text.harvestDate, _harvest, (d) => _harvest = d),
        AppTextField(
          controller: _needs,
          label: text.irrigationNeeds,
          validator: (_) => null,
        ),
        AppTextField(
          controller: _notes,
          label: text.notes,
          validator: (_) => null,
        ),
        FilledButton(
          onPressed: saving ? null : _submit,
          child: Text(text.save),
        ),
      ],
    );
  }
}
