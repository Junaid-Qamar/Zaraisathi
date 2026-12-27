import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../models/farm_model.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/maps/farm_location_panel.dart';
import '../../services/location/farm_location.dart';

/// Adds a farm, or edits one when [farmId] is given.
class FarmFormView extends StatelessWidget {
  const FarmFormView({super.key, this.farmId});

  final String? farmId;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final viewModel = context.watch<FarmViewModel>();
    if (farmId == null) return const _FarmForm();

    final farm = viewModel.byId(farmId!);
    if (farm != null) return _FarmForm(farm: farm);
    return FormPage(
      title: text.edit,
      children: [
        if (viewModel.isLoading)
          const Center(child: CircularProgressIndicator())
        else
          Text(text.notFound),
      ],
    );
  }
}

class _FarmForm extends StatefulWidget {
  const _FarmForm({this.farm});

  final FarmModel? farm;

  @override
  State<_FarmForm> createState() => _FarmFormState();
}

class _FarmFormState extends State<_FarmForm> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.farm;
  late final _name = TextEditingController(text: _old?.name);
  late final _village = TextEditingController(text: _old?.village);
  late final _district = TextEditingController(text: _old?.district);
  late final _province = TextEditingController(text: _old?.province);
  late final _area = TextEditingController(text: _old?.area.toString());
  late final _latitude =
      TextEditingController(text: _old?.latitude?.toString());
  late final _longitude =
      TextEditingController(text: _old?.longitude?.toString());
  late LandUnit _unit = _old?.unit ?? LandUnit.acre;
  late SoilType _soil = _old?.soil ?? SoilType.loam;
  late WaterSource _source = _old?.waterSource ?? WaterSource.canal;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _village,
      _district,
      _province,
      _area,
      _latitude,
      _longitude,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final point = FarmCoordinates.parse(_latitude.text, _longitude.text);
    final viewModel = context.read<FarmViewModel>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final text = AppLocalizations.of(context);

    final ok = await viewModel.save(FarmModel(
      id: _old?.id ?? '',
      userId: viewModel.userId,
      name: _name.text.trim(),
      village: _village.text.trim(),
      district: _district.text.trim(),
      province: _province.text.trim(),
      area: double.parse(_area.text.trim()),
      unit: _unit,
      soil: _soil,
      waterSource: _source,
      latitude: point?.latitude,
      longitude: point?.longitude,
    ));
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? text.saved : text.errorUnknown)),
    );
    if (ok) router.goNamed(AppRoutes.farms);
  }

  Widget _choice<T>(String label, T value, List<T> values,
      String Function(T) name, void Function(T) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final item in values)
            DropdownMenuItem(value: item, child: Text(name(item))),
        ],
        onChanged: (item) {
          if (item != null) onChanged(item);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final saving = context.watch<FarmViewModel>().isSaving;
    const number =
        TextInputType.numberWithOptions(decimal: true, signed: true);

    return FormPage(
      title: _old == null ? text.addFarm : text.edit,
      formKey: _formKey,
      maxWidth: 720,
      children: [
        AppTextField(
            controller: _name,
            label: text.farmName,
            validator: Validators.required),
        AppTextField(
            controller: _village,
            label: text.village,
            validator: Validators.required),
        AppTextField(
            controller: _district,
            label: text.district,
            validator: Validators.required),
        AppTextField(
            controller: _province,
            label: text.province,
            validator: Validators.required),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(text.areaHelp),
          ),
        ),
        const SizedBox(height: 8),
        _choice(text.landUnit, _unit, LandUnit.values, text.unitName,
            (v) => setState(() => _unit = v)),
        // Shows the same area in acres while typing.
        ValueListenableBuilder(
          valueListenable: _area,
          builder: (context, value, _) {
            final area = double.tryParse(value.text.trim());
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                controller: _area,
                keyboardType: number,
                decoration: InputDecoration(
                  labelText: '${text.landArea} (${text.unitName(_unit)})',
                  helperText: area == null || area <= 0
                      ? text.areaExample
                      : '= ${FarmModel.toAcres(area, _unit).toStringAsFixed(2)} ${text.unitAcre}',
                ),
                validator: (v) =>
                    text.validation(Validators.positiveNumber(v)),
              ),
            );
          },
        ),
        _choice(text.soilType, _soil, SoilType.values, text.soilName,
            (v) => _soil = v),
        _choice(text.waterSource, _source, WaterSource.values,
            text.sourceName, (v) => _source = v),
        FarmLocationEditor(
          latitude: _latitude, longitude: _longitude,
          searchQuery: () => [
            _village.text.trim(), _district.text.trim(), _province.text.trim(), 'Pakistan',
          ].where((value) => value.isNotEmpty).join(', '),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: saving ? null : _submit,
          child: Text(text.save),
        ),
      ],
    );
  }
}
