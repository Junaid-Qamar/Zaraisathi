import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class VillageWaterView extends StatelessWidget {
  const VillageWaterView({super.key});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final auth = context.watch<AuthViewModel>();
    final farmer = context.watch<ActingFarmer>().farmer ?? auth.profile;
    return FarmerScaffold(title: t.waterVillage, selected: null,
      body: farmer == null ? const SizedBox.shrink() : VillageWaterPanel(
        key: ValueKey(farmer.uid), farmer: farmer,
        canCoordinate: auth.profile?.role == UserRole.facilitator,
      ));
  }
}

/// Private to the assigned farmer and their authorized facilitator/advisor.
class VillageWaterPanel extends StatefulWidget {
  const VillageWaterPanel({super.key, required this.farmer, required this.canCoordinate});
  final UserModel farmer;
  final bool canCoordinate;
  @override
  State<VillageWaterPanel> createState() => _VillageWaterPanelState();
}
class _VillageWaterPanelState extends State<VillageWaterPanel> {
  CollectionReference<Map<String, dynamic>> _collection(String name) =>
    FirebaseFirestore.instance.collection('users').doc(widget.farmer.uid).collection(name);
  late final _turns = _collection('water_turns').orderBy('start', descending: true).limit(50).snapshots();
  late final _issues = _collection('water_issues').orderBy('createdAt', descending: true).limit(50).snapshots();
  bool _saving = false;

  Future<void> _write(Future<void> Function() action) async {
    if (_saving) return;
    final t = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.saved)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.writePermissionDenied)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addTurn() async {
    final now = DateTime.now();
    final date = await showDatePicker(context: context, initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day), lastDate: DateTime(now.year + 1, 12, 31));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null || !mounted) return;
    final t = AppLocalizations.of(context);
    final selected = await showDialog<(String, int)>(context: context, builder: (context) => _TurnDialog(text: t));
    if (selected == null || !mounted) return;
    final start = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final ref = _collection('water_turns').doc();
    await _write(() => FirebaseFirestore.instance.runTransaction<void>((tx) async {
      tx.set(ref, {'start': Timestamp.fromDate(start), 'source': selected.$1,
        'minutes': selected.$2, 'completed': false, 'createdAt': FieldValue.serverTimestamp()});
    }, timeout: const Duration(seconds: 20)));
  }

  Future<void> _report() async {
    final input = await showDialog<(String, String)>(context: context,
      builder: (_) => const _IssueDialog());
    if (input == null || !mounted) return;
    final ref = _collection('water_issues').doc();
    await _write(() => FirebaseFirestore.instance.runTransaction<void>((tx) async {
      tx.set(ref, {'category': input.$1, 'details': input.$2, 'resolved': false,
        'createdAt': FieldValue.serverTimestamp()});
    }, timeout: const Duration(seconds: 20)));
  }

  Future<void> _mark(DocumentReference<Map<String, dynamic>> ref, String field) =>
    _write(() => FirebaseFirestore.instance.runTransaction<void>((tx) async {
      final doc = await tx.get(ref);
      if (!doc.exists) throw StateError('Missing record');
      tx.update(ref, {field: true});
    }, timeout: const Duration(seconds: 20)));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String category(String? value) => switch(value) {
      'shortage' => t.waterIssueShortage, 'leak' => t.waterIssueLeak, _ => t.waterIssueOther,
    };
    String date(Object? value) => value is Timestamp ?
      DateFormat.yMMMd(locale).add_jm().format(value.toDate().toLocal()) : '—';
    return ListView(padding: const EdgeInsets.all(18), children: [
      Card(clipBehavior: Clip.antiAlias, margin: EdgeInsets.zero, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const FarmPhoto(FarmPhotos.irrigation, height: 166, width: double.infinity, radius: 0),
          Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.waterVillage, style: theme.textTheme.headlineSmall),
              Text('${widget.farmer.village} · ${widget.farmer.district}'),
              const SizedBox(height: 8), Text(t.waterVillageIntro),
            ])),
        ])),
      const SizedBox(height: 16),
      if (_saving) const LinearProgressIndicator(),
      Wrap(spacing: 10, runSpacing: 8, children: [
        if (widget.canCoordinate) FilledButton.icon(onPressed: _saving ? null : _addTurn,
          icon: const Icon(Icons.event_available), label: Text(t.waterAddTurn)),
        FilledButton.tonalIcon(onPressed: _saving ? null : _report,
          icon: const Icon(Icons.report_problem_outlined), label: Text(t.waterReport)),
      ]),
      const SizedBox(height: 16),
      Text(t.waterTurn, style: theme.textTheme.titleLarge),
      Text(t.waterTurnNote, style: theme.textTheme.bodySmall),
      if (!widget.canCoordinate) Text(t.waterFacilitatorOnly, style: theme.textTheme.bodySmall),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _turns, builder: (context, snapshot) {
        if (snapshot.hasError) return Text(t.errorUnknown);
        if (!snapshot.hasData) return const LinearProgressIndicator();
        if (snapshot.data!.docs.isEmpty) return Padding(padding: const EdgeInsets.all(12), child: Text(t.nothingScheduled));
        return Column(children: [for (final doc in snapshot.data!.docs)
          Card(child: ListTile(leading: const Icon(Icons.water_drop_outlined),
            title: Text(doc.data()['source'] == 'canal' ? t.sourceCanal : t.sourceTubewell),
            subtitle: Text('${date(doc.data()['start'])} · ${doc.data()['minutes']} min'),
            trailing: doc.data()['completed'] == true ? const Icon(Icons.check_circle_outline) :
              IconButton(tooltip: t.waterTurnCompleted, icon: const Icon(Icons.check),
                onPressed: _saving ? null : () => _mark(doc.reference, 'completed')))),
        ]);
      }),
      const SizedBox(height: 24),
      Text(t.waterReports, style: theme.textTheme.titleLarge),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _issues, builder: (context, snapshot) {
        if (snapshot.hasError) return Text(t.errorUnknown);
        if (!snapshot.hasData) return const LinearProgressIndicator();
        if (snapshot.data!.docs.isEmpty) return Padding(padding: const EdgeInsets.all(12), child: Text(t.nothingYet));
        return Column(children: [for (final doc in snapshot.data!.docs)
          Card(child: ListTile(leading: Icon(doc.data()['resolved'] == true ? Icons.check_circle_outline : Icons.warning_amber),
            title: Text(category(doc.data()['category'] as String?)),
            subtitle: Text('${doc.data()['details']}\n${date(doc.data()['createdAt'])}'),
            trailing: doc.data()['resolved'] == true ? Text(t.waterResolved) : widget.canCoordinate
              ? IconButton(tooltip: t.waterResolve, icon: const Icon(Icons.check),
                onPressed: _saving ? null : () => _mark(doc.reference, 'resolved')) : null)),
        ]);
      }),
    ]);
  }
}

class _TurnDialog extends StatefulWidget {
  const _TurnDialog({required this.text});
  final AppLocalizations text;
  @override
  State<_TurnDialog> createState() => _TurnDialogState();
}
class _TurnDialogState extends State<_TurnDialog> {
  String source = 'canal';
  int minutes = 60;
  @override
  Widget build(BuildContext context) {
    final t = widget.text;
    return AlertDialog(scrollable: true, title: Text(t.waterAddTurn), content: Column(
      mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: source, isExpanded: true,
          items: [DropdownMenuItem(value: 'canal', child: Text(t.sourceCanal)),
            DropdownMenuItem(value: 'tubewell', child: Text(t.sourceTubewell))],
          onChanged: (v) => setState(() => source = v!)),
        DropdownButtonFormField<int>(value: minutes, isExpanded: true,
          items: [for (final m in [30, 60, 90, 120, 180, 240, 360, 480])
            DropdownMenuItem(value: m, child: Text('$m min'))],
          onChanged: (v) => setState(() => minutes = v!)),
      ]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, (source, minutes)), child: Text(t.save))]);
  }
}

class _IssueDialog extends StatefulWidget {
  const _IssueDialog();
  @override
  State<_IssueDialog> createState() => _IssueDialogState();
}
class _IssueDialogState extends State<_IssueDialog> {
  String category = 'shortage';
  final details = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() { details.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(scrollable: true, title: Text(t.waterReport), content: Form(key: form,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: category, isExpanded: true,
          items: [for (final (value, label) in [('shortage', t.waterIssueShortage),
            ('leak', t.waterIssueLeak), ('other', t.waterIssueOther)])
            DropdownMenuItem(value: value, child: Text(label, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() => category = v!)),
        const SizedBox(height: 12),
        TextFormField(controller: details, minLines: 2, maxLines: 4, maxLength: 500,
          decoration: InputDecoration(labelText: t.details),
          validator: (v) => (v ?? '').trim().isEmpty ? t.errorRequired : null),
      ])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(onPressed: () {
          if (form.currentState!.validate()) Navigator.pop(context, (category, details.text.trim()));
        }, child: Text(t.save))]);
  }
}
