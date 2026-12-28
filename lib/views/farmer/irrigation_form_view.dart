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
import '../../models/irrigation_model.dart';
import '../../services/irrigation/recommendation_engine.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/common/farm_photos.dart';
import '../../viewmodels/connectivity_viewmodel.dart';

/// Schedules an irrigation, or records water already given.
class IrrigationFormView extends StatefulWidget {
  const IrrigationFormView({super.key, required this.isRecord, this.cropId, this.scheduleId});

  final bool isRecord;
  final String? cropId, scheduleId;

  @override
  State<IrrigationFormView> createState() => _IrrigationFormViewState();
}

class _IrrigationFormViewState extends State<IrrigationFormView> {
  final _formKey = GlobalKey<FormState>();
  final _litres = TextEditingController();
  final _planned = TextEditingController();
  final _flow = TextEditingController();
  final _hours = TextEditingController();
  final _notes = TextEditingController();
  late String? _cropId = widget.cropId;
  DateTime? _date;
  bool _usePump = false;

  @override
  void dispose() {
    _litres.dispose();
    _planned.dispose();
    _flow.dispose();
    _hours.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit(
      FarmModel farm, CropModel crop, Recommendation? advice, ScheduleModel? schedule) async {
    if (!_formKey.currentState!.validate()) return;
    final viewModel = context.read<IrrigationViewModel>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final text = AppLocalizations.of(context);
    final date = _date ??
        (widget.isRecord ? DateTime.now() : advice?.nextDate) ??
        DateTime.now();

    if (viewModel.isSaving) return;
    final bool ok;
    if (widget.isRecord) {
      // Litres per second x seconds, or the figure typed in.
      final litres = _usePump
          ? double.parse(_flow.text.trim()) *
              double.parse(_hours.text.trim()) *
              3600
          : double.parse(_litres.text.trim());
      if (!litres.isFinite || litres <= 0) {
        messenger.showSnackBar(SnackBar(content: Text(text.errorInvalidNumber)));
        return;
      }
      ok = await viewModel.addRecord(WaterRecordModel(
        userId: viewModel.userId,
        farmId: farm.id,
        cropId: crop.id,
        date: date,
        litres: litres,
        isEstimate: false,
        notes: _notes.text.trim(),
      ), schedule: schedule);
    } else {
      ok = await viewModel.saveSchedule(ScheduleModel(
        userId: viewModel.userId,
        farmId: farm.id,
        cropId: crop.id,
        date: date,
        estimatedLitres: _planned.text.trim().isEmpty ? advice!.litres : double.parse(_planned.text.trim()),
      ));
    }
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(ok
        ? (schedule != null ? text.irrigationCompleted : text.saved)
        : schedule != null ? text.linkedRecordFailed : text.errorUnknown)));
    if (ok) router.goNamed(AppRoutes.irrigation);
  }

  Widget _number(TextEditingController controller, String label) {
    final text = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: controller == _litres ? const ValueKey('measured-litres') : null,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
        validator: (value) =>
            text.validation(Validators.positiveNumber(value)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final irrigation = context.watch<IrrigationViewModel>();
    final title =
        widget.isRecord ? text.recordWater : text.scheduleIrrigation;

    final online = context.watch<ConnectivityViewModel>().isOnline;
    final linked = widget.isRecord && widget.scheduleId != null;
    final schedule = linked ? irrigation.scheduleById(widget.scheduleId!) : null;
    if (linked && (irrigation.isLoading || farms.isLoading || crops.isLoading)) {
      return FormPage(title: title, children: const [Center(child: CircularProgressIndicator())]);
    }
    if (linked && (irrigation.hasError || schedule == null || schedule.completed ||
        farms.byId(schedule.farmId) == null || crops.byId(schedule.cropId)?.farmId != schedule.farmId)) {
      return FormPage(title: title, children: [
        WorkspaceEmpty(icon: Icons.event_busy, text: text.workflowChanged,
          action: TextButton(onPressed: () => context.goNamed(AppRoutes.irrigation), child: Text(text.irrigation))),
      ]);
    }
    final usable = crops.items
        .where((c) => (linked ? c.id == schedule!.cropId : c.isActive) && farms.byId(c.farmId) != null)
        .toList();

    if (farms.isLoading || crops.isLoading || farms.hasError || crops.hasError || usable.isEmpty) {
      return FormPage(
        title: title,
        children: [
          if (farms.isLoading || crops.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (farms.hasError || crops.hasError) Text(text.errorUnknown)
          else ...[
            Text(text.addCropFirst, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.goNamed(AppRoutes.cropNew),
              child: Text(text.addCrop),
            ),
          ],
        ],
      );
    }

    final crop = usable.firstWhere((c) => c.id == (schedule?.cropId ?? _cropId),
        orElse: () => usable.first);
    final farm = farms.byId(crop.farmId)!;
    final advice = RecommendationEngine.recommend(
      farm: farm,
      crop: crop,
      today: DateTime.now(),
      lastIrrigation: irrigation.lastIrrigation(crop.id),
    );
    final date = _date ??
        (widget.isRecord ? DateTime.now() : advice?.nextDate) ??
        DateTime.now();

    return FormPage(
      title: title,
      formKey: _formKey,
      maxWidth: 720,
      footer: FilledButton.icon(key: const ValueKey('save-irrigation-record'),
        icon: irrigation.isSaving ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
        onPressed: irrigation.isSaving || (linked && !online) ? null : () => _submit(farm, crop, advice, schedule),
        label: Text(irrigation.isSaving ? text.locationSaving : text.save)),
      children: [
        WorkspaceHero(asset: FarmPhotos.irrigation, title: title,
          subtitle: linked ? text.linkedRecordIntro : widget.isRecord ? text.recordWaterIntro : text.planIrrigationIntro,
          tint: const Color(0xFF14506A)),
        const SizedBox(height: 14),
        if (linked) ...[
          Card(child: ListTile(leading: const Icon(Icons.event_available_outlined), title: Text(text.cropTitle(crop)),
            subtitle: Text('${farm.name} · ${formatDate(schedule!.date)} · ${text.estimated}: ${schedule.estimatedLitres.round()} ${text.litres}'))),
          if (!online) Text(text.writeConnectionRequired, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ] else
        DropdownButtonFormField<String>(
          key: ValueKey(crop.id), value: crop.id, isExpanded: true,
          decoration: InputDecoration(labelText: text.cropLabel),
          items: [
            for (final item in usable)
              DropdownMenuItem(
                value: item.id,
                child: Text(
                    '${text.cropTitle(item)} - ${farms.byId(item.farmId)!.name}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => setState(() {
            _cropId = id;
            _date = null;
            _planned.clear();
          }),
        ),
        const SizedBox(height: 12),
        if (advice != null && !widget.isRecord)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text.estimate,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(
                      '${text.soilType}: ${text.soilName(farm.soil)} · ${text.stageName(crop.stage)}'),
                  Text(
                      '${text.waterSource}: ${text.sourceName(farm.waterSource)}'),
                  Text(
                      '${text.cultivatedArea}: ${crop.area} ${text.unitName(farm.unit)}'),
                  Text('${text.lastIrrigation}: ${formatDate(advice.lastDate)}'),
                  Text('${text.intervalDays}: ${advice.intervalDays}'),
                  Text('${text.nextSuggested}: ${formatDate(advice.nextDate)}'),
                  Text(
                      '${text.estimated}: ${advice.litres.round()} ${text.litres} (${advice.depthMm.round()} mm)'),
                  const SizedBox(height: 8),
                  Text(text.estimateWarning),
                  const SizedBox(height: 8),
                  // General water-saving tips.
                  Text(switch (farm.soil) {
                    SoilType.clay => text.tipClay,
                    SoilType.sandy => text.tipSandy,
                    _ => text.tipGeneral,
                  }),
                ],
              ),
            ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(text.date),
          subtitle: Text(formatDate(date)),
          trailing: const Icon(Icons.calendar_today),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2000),
              // Water cannot be recorded for a future day.
              lastDate: widget.isRecord ? DateTime.now() : DateTime(2100),
            );
            if (picked != null && mounted) setState(() => _date = picked);
          },
        ),
        if (!widget.isRecord) ...[
          TextFormField(key: const ValueKey('planned-litres'), controller: _planned,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: text.plannedWaterAmount,
              hintText: advice != null && advice.litres > 0 ? advice.litres.toStringAsFixed(0) : null,
              helperText: advice != null && advice.litres > 0 ? text.plannedAmountOptional : text.plannedAmountRequired, helperMaxLines: 3),
            validator: (value) => (value ?? '').trim().isEmpty && advice != null && advice.litres.isFinite && advice.litres > 0
              ? null : text.validation(Validators.positiveNumber(value))),
          const SizedBox(height: 14),
        ],
        if (widget.isRecord) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(text.usePump),
            value: _usePump,
            onChanged: (value) => setState(() => _usePump = value),
          ),
          if (_usePump) ...[
            _number(_flow, text.pumpFlow),
            _number(_hours, text.hoursRun),
            if (double.tryParse(_flow.text) != null && double.tryParse(_hours.text) != null &&
                (double.parse(_flow.text) * double.parse(_hours.text) * 3600).isFinite &&
                double.parse(_flow.text) > 0 && double.parse(_hours.text) > 0)
              Card(child: ListTile(leading: const Icon(Icons.calculate_outlined), title: Text(
                '${(double.parse(_flow.text) * double.parse(_hours.text) * 3600).round()} ${text.litres}'))),

          ] else
            _number(_litres, text.waterLitres),
          TextFormField(
            controller: _notes,
            decoration: InputDecoration(labelText: text.notes),
          ),
          const SizedBox(height: 12),
        ],

      ],
    );
  }
}
