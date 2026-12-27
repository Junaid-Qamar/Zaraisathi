import 'package:flutter/material.dart';
import '../core/models.dart';
import '../data/backend.dart';
import 'design.dart';
import 'records.dart';

class StaffPage extends StatefulWidget {
  final Backend backend;
  final Profile user;
  const StaffPage({super.key, required this.backend, required this.user});
  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  late Stream<SnapshotData<Profile>> stream;
  String query = '';
  bool pendingOnly = false;
  bool get admin => widget.user.role == Role.admin;
  @override
  void initState() {
    super.initState();
    stream = widget.backend.users(facilitatorId: admin ? null : widget.user.id);
  }

  Future<void> role(Profile target, Role value, String status) async {
    if (!await confirm(
      context,
      'Update account role?',
      '${target.name} will have ${value.label.toLowerCase()} access.',
      action: 'Update',
    )) {
      return;
    }
    try {
      await widget.backend.setRole(target, value, status);
      if (mounted) toast(context, 'Account role updated.');
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  Future<void> assign(Profile farmer, List<Profile> all) async {
    final options = all.where((p) => p.role == Role.facilitator).toList();
    String selected =
        options.any((p) => p.id == farmer.facilitatorId)
            ? farmer.facilitatorId
            : '';
    final value = await showDialog<String>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, update) => AlertDialog(
                  title: const Text('Assign village facilitator'),
                  content: DropdownButtonFormField<String>(
                    value: selected,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Facilitator'),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Unassigned'),
                      ),
                      ...options.map(
                        (p) =>
                            DropdownMenuItem(value: p.id, child: Text(p.name)),
                      ),
                    ],
                    onChanged: (v) => update(() => selected = v!),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, selected),
                      child: const Text('Save'),
                    ),
                  ],
                ),
          ),
    );
    if (value == null) return;
    try {
      await widget.backend.assignFacilitator(farmer, value);
      if (mounted) toast(context, 'Facilitator assignment saved.');
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(
        admin ? 'User management' : 'Assigned farmers',
        admin
            ? 'Approve staff requests and manage facilitator access.'
            : 'Help your assigned farmers maintain accurate farm records.',
      ),
      const SizedBox(height: 20),
      TextField(
        onChanged:
            (value) => setState(() => query = value.toLowerCase().trim()),
        decoration: const InputDecoration(
          hintText: 'Search name, district or email',
          prefixIcon: Icon(Icons.search),
        ),
      ),
      if (admin)
        SwitchListTile(
          title: const Text('Only pending staff requests'),
          value: pendingOnly,
          onChanged: (v) => setState(() => pendingOnly = v),
        ),
      const SizedBox(height: 12),
      StreamBuilder<SnapshotData<Profile>>(
        stream: stream,
        builder: (context, s) {
          if (s.hasError) return const LoadError();
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final state = s.data!, all = state.items;
          final list =
              all
                  .where(
                    (p) =>
                        (!pendingOnly || p.requestStatus == 'pending') &&
                        '${p.name} ${p.district} ${p.email}'
                            .toLowerCase()
                            .contains(query),
                  )
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SyncBanner(
                cache: state.fromCache,
                pending: state.pending,
                demo: widget.backend.demo,
              ),
              const SizedBox(height: 14),
              if (admin)
                Panel(
                  child: Wrap(
                    spacing: 25,
                    runSpacing: 10,
                    children: [
                      Text(
                        '${all.length} users',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${all.where((u) => u.requestStatus == 'pending').length} pending requests',
                        style: const TextStyle(color: muted, fontSize: 17),
                      ),
                    ],
                  ),
                ),
              if (admin) const SizedBox(height: 13),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.group_outlined,
                  title: 'No matching users',
                  message:
                      'Users will appear here when registered or assigned.',
                ),
              ...list.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: mint,
                          child: Text(
                            initial(p.name),
                            style: const TextStyle(
                              color: forest,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${p.email} · ${p.district}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 13,
                                ),
                              ),
                              if (p.phone.isNotEmpty)
                                Text(
                                  p.phone,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  StatusPill(p.role.label),
                                  if (p.requestStatus == 'pending')
                                    StatusPill(
                                      'Requested: ${p.requestedRole.label}',
                                    ),
                                  if (p.role == Role.farmer &&
                                      p.facilitatorId.isNotEmpty)
                                    const StatusPill('Facilitator assigned'),
                                ],
                              ),
                              if (admin &&
                                  p.role != Role.admin &&
                                  p.id != widget.user.id)
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    if (p.requestStatus == 'pending') ...[
                                      TextButton(
                                        onPressed:
                                            () => role(
                                              p,
                                              p.requestedRole,
                                              'approved',
                                            ),
                                        child: const Text('Approve request'),
                                      ),
                                      TextButton(
                                        onPressed:
                                            () => role(
                                              p,
                                              Role.farmer,
                                              'rejected',
                                            ),
                                        child: const Text('Reject request'),
                                      ),
                                    ],
                                    if (p.role == Role.farmer)
                                      TextButton(
                                        onPressed: () => assign(p, all),
                                        child: const Text('Assign facilitator'),
                                      ),
                                    if (p.role == Role.advisor ||
                                        p.role == Role.facilitator)
                                      TextButton(
                                        onPressed:
                                            () => role(
                                              p,
                                              Role.farmer,
                                              'rejected',
                                            ),
                                        child: const Text(
                                          'Revoke staff access',
                                        ),
                                      ),
                                  ],
                                ),
                              if (!admin)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: FilledButton.tonalIcon(
                                    onPressed:
                                        () => Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder:
                                                (context) => FarmerWorkspace(
                                                  backend: widget.backend,
                                                  farmer: p,
                                                ),
                                          ),
                                        ),
                                    icon: const Icon(Icons.folder_open),
                                    label: const Text('Open farm records'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ],
  );
}

class FarmerWorkspace extends StatefulWidget {
  final Backend backend;
  final Profile farmer;
  const FarmerWorkspace({
    super.key,
    required this.backend,
    required this.farmer,
  });
  @override
  State<FarmerWorkspace> createState() => _FarmerWorkspaceState();
}

class _FarmerWorkspaceState extends State<FarmerWorkspace> {
  RecordKind selected = RecordKind.farms;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.farmer.name)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Farmer workspace',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.farmer.district,
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children:
                      RecordKind.values
                          .map(
                            (k) => ChoiceChip(
                              label: Text(k.label),
                              selected: k == selected,
                              onSelected: (_) => setState(() => selected = k),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 20),
                RecordsPage(
                  key: ValueKey(selected),
                  backend: widget.backend,
                  owner: widget.farmer.id,
                  kind: selected,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
