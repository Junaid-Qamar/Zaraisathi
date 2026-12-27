import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/models.dart';
import '../data/backend.dart';
import 'design.dart';

class RecordsPage extends StatefulWidget {
  final Backend backend;
  final String owner;
  final RecordKind kind;
  const RecordsPage({
    super.key,
    required this.backend,
    required this.owner,
    required this.kind,
  });
  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  late Stream<SnapshotData<Entry>> stream;
  String query = '';
  @override
  void initState() {
    super.initState();
    stream = widget.backend.records(widget.owner, widget.kind);
  }

  @override
  void didUpdateWidget(covariant RecordsPage old) {
    super.didUpdateWidget(old);
    if (old.owner != widget.owner || old.kind != widget.kind) {
      stream = widget.backend.records(widget.owner, widget.kind);
      query = '';
    }
  }

  Future<void> edit([Entry? item]) async {
    await showDialog<void>(
      context: context,
      builder:
          (context) => RecordEditor(
            backend: widget.backend,
            owner: widget.owner,
            kind: widget.kind,
            item: item,
          ),
    );
  }

  Future<void> delete(Entry item) async {
    if (!await confirm(
      context,
      'Delete ${widget.kind.singular}?',
      'This record will be removed. Historical records linked to its name are retained.',
      action: 'Delete',
      danger: true,
    )) {
      return;
    }
    try {
      await widget.backend.deleteRecord(widget.owner, widget.kind, item.id);
      if (mounted) {
        toast(
          context,
          widget.backend.demo
              ? 'Record deleted'
              : 'Delete saved locally; sync when online.',
        );
      }
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  Future<void> markComplete(Entry item) async {
    if (!await confirm(
      context,
      'Complete irrigation?',
      'Mark this schedule as completed?',
      action: 'Complete',
    )) {
      return;
    }
    try {
      await widget.backend.saveRecord(widget.owner, widget.kind, {
        'status': 'Completed',
      }, id: item.id);
      if (mounted) toast(context, 'Schedule marked completed.');
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  String description(Entry e) => switch (widget.kind) {
    RecordKind.farms =>
      '${numberText(e.number('area'))} acres · ${e.text('district')} · ${e.text('village')}',
    RecordKind.crops =>
      '${e.text('farmName')} · ${numberText(e.number('area'))} acres · ${e.text('season')}',
    RecordKind.irrigation =>
      '${e.text('farmName')} · ${e.text('date')} · ${numberText(e.number('litres'))} L planned',
    RecordKind.water =>
      '${e.text('farmName')} · ${e.text('date')} · ${numberText(e.number('litres'))} L',
    RecordKind.expenses =>
      '${e.text('farmName')} · ${e.text('date')} · PKR ${numberText(e.number('amount'))}',
    RecordKind.activities =>
      '${e.text('farmName')} · ${e.text('date')} · ${e.text('category')}',
  };
  String get subtitle => switch (widget.kind) {
    RecordKind.farms => 'Manage plots, acreage and locations.',
    RecordKind.crops =>
      'Track growing seasons, planting dates and crop progress.',
    RecordKind.irrigation => 'Schedule irrigation and mark completed tasks.',
    RecordKind.water => 'Record actual water consumption in litres.',
    RecordKind.expenses =>
      'Track farm income and expenses in Pakistani rupees.',
    RecordKind.activities =>
      'Keep a history of farm work and field observations.',
  };
  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final addAction = FilledButton.icon(
      onPressed: () => edit(),
      icon: const Icon(Icons.add),
      label: Text('Add ${kind.singular}'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(kind.label, subtitle, action: addAction),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => setState(() => query = v.toLowerCase().trim()),
          decoration: InputDecoration(
            hintText: 'Search ${kind.label.toLowerCase()}',
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        StreamBuilder<SnapshotData<Entry>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const LoadError();
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(25),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final status = snapshot.data!;
            final all = status.items;
            final filtered =
                all
                    .where(
                      (e) =>
                          query.isEmpty ||
                          [
                            e.text(kind.titleField),
                            description(e),
                            e.text('notes'),
                            e.text('status'),
                            e.text('type'),
                          ].join(' ').toLowerCase().contains(query),
                    )
                    .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SyncBanner(
                  pending: status.pending,
                  cache: status.fromCache,
                  demo: widget.backend.demo,
                ),
                const SizedBox(height: 14),
                if (kind == RecordKind.water ||
                    kind == RecordKind.expenses) ...[
                  Panel(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: mint,
                          child: Icon(kindIcon(kind), color: green),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kind == RecordKind.water
                                    ? 'Total logged consumption'
                                    : 'Net income (all records)',
                                style: const TextStyle(color: muted),
                              ),
                              Text(
                                kind == RecordKind.water
                                    ? '${numberText(sumField(all, 'litres'))} L'
                                    : 'PKR ${numberText(netIncome(all))}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (filtered.isEmpty)
                  EmptyState(
                    icon: kindIcon(kind),
                    title:
                        query.isEmpty
                            ? 'No ${kind.label.toLowerCase()} yet'
                            : 'No results',
                    message:
                        query.isEmpty
                            ? 'Add your first ${kind.singular} to get started.'
                            : 'Try another search.',
                    action: query.isEmpty ? addAction : null,
                  )
                else
                  ...filtered.map((e) {
                    final state = e.text('status', e.text('type'));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (e.text('photoPath').isNotEmpty)
                              RecordPhoto(
                                backend: widget.backend,
                                path: e.text('photoPath'),
                              )
                            else
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: mint,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(kindIcon(kind), color: green),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.text(kind.titleField, 'Untitled'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    description(e),
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (e.text('notes').isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      e.text('notes'),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if (state.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    StatusPill(state),
                                  ],
                                  if (kind == RecordKind.irrigation &&
                                      isDue(e, DateTime.now()))
                                    const Padding(
                                      padding: EdgeInsets.only(top: 5),
                                      child: Text(
                                        'Due today or overdue',
                                        style: TextStyle(
                                          color: Color(0xFF916019),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Record actions',
                              onSelected: (v) {
                                if (v == 'edit') edit(e);
                                if (v == 'delete') delete(e);
                                if (v == 'complete') markComplete(e);
                              },
                              itemBuilder:
                                  (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                    if (kind == RecordKind.irrigation &&
                                        state == 'Scheduled')
                                      const PopupMenuItem(
                                        value: 'complete',
                                        child: Text('Mark completed'),
                                      ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete'),
                                    ),
                                  ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ],
    );
  }
}

class RecordPhoto extends StatefulWidget {
  final Backend backend;
  final String path;
  const RecordPhoto({super.key, required this.backend, required this.path});
  @override
  State<RecordPhoto> createState() => _RecordPhotoState();
}

class _RecordPhotoState extends State<RecordPhoto> {
  late Future<Uint8List?> photo;
  @override
  void initState() {
    super.initState();
    photo = widget.backend.loadPhoto(widget.path);
  }

  @override
  void didUpdateWidget(covariant RecordPhoto old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) photo = widget.backend.loadPhoto(widget.path);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: photo,
    builder:
        (context, snapshot) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 48,
            height: 48,
            child:
                snapshot.hasData
                    ? Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined),
                    )
                    : const ColoredBox(
                      color: mint,
                      child: Icon(Icons.image_outlined, color: green),
                    ),
          ),
        ),
  );
}

class RecordEditor extends StatefulWidget {
  final Backend backend;
  final String owner;
  final RecordKind kind;
  final Entry? item;
  const RecordEditor({
    super.key,
    required this.backend,
    required this.owner,
    required this.kind,
    this.item,
  });
  @override
  State<RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<RecordEditor> {
  final form = GlobalKey<FormState>();
  final controllers = <String, TextEditingController>{};
  final choices = <String, String>{};
  String? farmId, farmName, error;
  late DateTime date;
  late Stream<SnapshotData<Entry>> farmStream;
  bool saving = false, uploading = false;
  String photoPath = '';
  @override
  void initState() {
    super.initState();
    farmId = widget.item?.text('farmId');
    if (farmId?.isEmpty ?? false) farmId = null;
    farmName = widget.item?.text('farmName');
    date = widget.item?.date('date') ?? DateTime.now();
    photoPath = widget.item?.text('photoPath') ?? '';
    farmStream = widget.backend.records(widget.owner, RecordKind.farms);
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController ctrl(String key) => controllers.putIfAbsent(
    key,
    () => TextEditingController(text: widget.item?.text(key) ?? ''),
  );
  Widget textField(
    String key,
    String label, {
    bool optional = false,
    bool numeric = false,
    int max = 120,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: ctrl(key),
        maxLength: max,
        maxLines: lines,
        keyboardType:
            numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: (value) {
          final v = value?.trim() ?? '';
          if (optional && v.isEmpty) return null;
          if (v.isEmpty) return 'Required';
          if (numeric) {
            final n = double.tryParse(v);
            if (n == null || !n.isFinite || n <= 0 || n > 1000000000) {
              return 'Enter a positive number up to 1 billion';
            }
          }
          return null;
        },
      ),
    );
  }

  Widget select(String key, String label, List<String> options) {
    final existing = widget.item?.text(key) ?? '';
    final current = choices.putIfAbsent(
      key,
      () => options.contains(existing) ? existing : options.first,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: DropdownButtonFormField<String>(
        value: current,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items:
            options
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
        onChanged: saving ? null : (v) => setState(() => choices[key] = v!),
      ),
    );
  }

  Widget farmField() => StreamBuilder<SnapshotData<Entry>>(
    stream: farmStream,
    builder: (context, s) {
      if (s.hasError) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text('Unable to load farms.'),
        );
      }
      if (!s.hasData) {
        return const Padding(
          padding: EdgeInsets.all(12),
          child: LinearProgressIndicator(),
        );
      }
      final farms = s.data!.items;
      final value = farms.any((f) => f.id == farmId) ? farmId : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Farm',
            helperText:
                farms.isEmpty
                    ? 'Add a farm before creating this record.'
                    : null,
          ),
          items:
              farms
                  .map(
                    (f) => DropdownMenuItem(
                      value: f.id,
                      child: Text(f.text('name')),
                    ),
                  )
                  .toList(),
          onChanged:
              farms.isEmpty
                  ? null
                  : (v) => setState(() {
                    farmId = v;
                    farmName = farms.firstWhere((f) => f.id == v).text('name');
                  }),
          validator: (v) => v == null ? 'Select a farm' : null,
        ),
      );
    },
  );
  Widget dateField() => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: OutlinedButton.icon(
      onPressed:
          saving
              ? null
              : () async {
                final chosen = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (chosen != null && mounted) setState(() => date = chosen);
              },
      icon: const Icon(Icons.calendar_month_outlined),
      label: Text(
        '${widget.kind == RecordKind.crops ? 'Planting date' : 'Date'}: ${dayString(date)}',
      ),
    ),
  );
  Future<void> photo() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 83,
      );
      if (image == null || !mounted) return;
      setState(() => uploading = true);
      final bytes = await image.readAsBytes();
      final filename = image.name.toLowerCase();
      final mime =
          filename.endsWith('.png')
              ? 'image/png'
              : filename.endsWith('.webp')
              ? 'image/webp'
              : (filename.endsWith('.jpeg') || filename.endsWith('.jpg'))
              ? 'image/jpeg'
              : image.mimeType ?? '';
      photoPath = await widget.backend.uploadPhoto(widget.owner, bytes, mime);
      if (mounted) setState(() => error = null);
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (widget.kind != RecordKind.farms &&
        (farmId == null || farmName == null)) {
      setState(() => error = 'Select a farm.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final data = <String, dynamic>{...choices};
    for (final e in controllers.entries) {
      final v = e.value.text.trim();
      data[e.key] =
          ['area', 'amount', 'litres'].contains(e.key) ? double.parse(v) : v;
    }
    if (widget.kind != RecordKind.farms) {
      data.addAll({
        'farmId': farmId,
        'farmName': farmName,
        'date': dayString(date),
      });
    }
    if (widget.kind == RecordKind.crops) data['photoPath'] = photoPath;
    try {
      await widget.backend.saveRecord(
        widget.owner,
        widget.kind,
        data,
        id: widget.item?.id,
      );
      if (mounted) {
        toast(
          context,
          widget.backend.demo
              ? 'Record saved'
              : 'Saved locally; changes sync with Firebase when connected.',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return AlertDialog(
      title: Text('${widget.item == null ? 'Add' : 'Edit'} ${kind.singular}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (kind == RecordKind.farms) ...[
                  textField('name', 'Farm name', max: 100),
                  textField('area', 'Area (acres)', numeric: true),
                  textField('district', 'District'),
                  textField('village', 'Village / location', optional: true),
                ] else ...[
                  farmField(),
                  if (kind == RecordKind.crops) ...[
                    textField('name', 'Crop name'),
                    textField('area', 'Planted area (acres)', numeric: true),
                    select('season', 'Season', ['Rabi', 'Kharif', 'Other']),
                    select('status', 'Status', [
                      'Planned',
                      'Growing',
                      'Harvested',
                      'Failed',
                    ]),
                  ],
                  if (kind == RecordKind.irrigation ||
                      kind == RecordKind.water) ...[
                    select('method', 'Water source / method', [
                      'Canal',
                      'Tube well',
                      'Drip',
                      'Sprinkler',
                      'Rainwater',
                      'Other',
                    ]),
                    textField(
                      'litres',
                      kind == RecordKind.irrigation
                          ? 'Planned litres'
                          : 'Actual litres',
                      numeric: true,
                    ),
                    if (kind == RecordKind.irrigation)
                      select('status', 'Status', [
                        'Scheduled',
                        'Completed',
                        'Cancelled',
                      ]),
                  ],
                  if (kind == RecordKind.expenses) ...[
                    textField('title', 'Transaction description'),
                    textField('amount', 'Amount (PKR)', numeric: true),
                    select('type', 'Type', ['Expense', 'Income']),
                  ],
                  if (kind == RecordKind.activities) ...[
                    textField('title', 'Activity title'),
                    select('category', 'Category', [
                      'Land preparation',
                      'Planting',
                      'Fertilizer',
                      'Pest observation',
                      'Harvest',
                      'Other',
                    ]),
                  ],
                  dateField(),
                ],
                textField(
                  'notes',
                  'Notes (optional)',
                  optional: true,
                  max: 600,
                  lines: 3,
                ),
                if (kind == RecordKind.crops) ...[
                  if (photoPath.isNotEmpty)
                    Row(
                      children: [
                        RecordPhoto(backend: widget.backend, path: photoPath),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('Photo attached')),
                        TextButton(
                          onPressed: () => setState(() => photoPath = ''),
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  OutlinedButton.icon(
                    onPressed: saving || uploading ? null : photo,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(uploading ? 'Uploading…' : 'Attach crop photo'),
                  ),
                  const Text(
                    'Photo uploads require a connection in Firebase mode.',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
                if (error != null)
                  Text(error!, style: TextStyle(color: Colors.red.shade800)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving || uploading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving || uploading ? null : save,
          child: Text(saving ? 'Saving…' : 'Save record'),
        ),
      ],
    );
  }
}
