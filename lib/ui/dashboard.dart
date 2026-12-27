import 'package:flutter/material.dart';
import '../core/models.dart';
import '../data/backend.dart';
import 'design.dart';

class DashboardPage extends StatefulWidget {
  final Backend backend;
  final Profile user;
  final void Function(String) navigate;
  const DashboardPage({
    super.key,
    required this.backend,
    required this.user,
    required this.navigate,
  });
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Map<RecordKind, Stream<SnapshotData<Entry>>> streams;
  late Stream<SnapshotData<Entry>> consultations;
  late Stream<SnapshotData<Profile>> staff;
  @override
  void initState() {
    super.initState();
    streams =
        widget.user.role == Role.farmer
            ? {
              for (final k in RecordKind.values)
                k: widget.backend.records(widget.user.id, k),
            }
            : {};
    consultations = widget.backend.consultations(widget.user);
    if (widget.user.role == Role.admin ||
        widget.user.role == Role.facilitator) {
      staff = widget.backend.users(
        facilitatorId:
            widget.user.role == Role.facilitator ? widget.user.id : null,
      );
    }
  }

  Widget metric(
    RecordKind kind,
    String label,
    String Function(List<Entry>) value, [
    String? suffix,
  ]) {
    return StreamBuilder<SnapshotData<Entry>>(
      stream: streams[kind],
      builder:
          (context, s) => MetricCard(
            icon: kindIcon(kind),
            label: label,
            value:
                s.hasError
                    ? 'Unavailable'
                    : s.hasData
                    ? value(s.data!.items)
                    : '—',
            detail: s.hasData && s.data!.pending ? 'Waiting to sync' : suffix,
            onTap: () => widget.navigate(kind.name),
          ),
    );
  }

  Widget roleSummary() {
    final role = widget.user.role;
    if (role == Role.advisor) {
      return StreamBuilder<SnapshotData<Entry>>(
        stream: consultations,
        builder: (context, s) {
          if (s.hasError) return const LoadError();
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = s.data!.items;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MetricGrid(
                children: [
                  MetricCard(
                    icon: Icons.forum_outlined,
                    label: 'Open consultations',
                    value:
                        '${all.where((e) => e.text('status') == 'Open').length}',
                    onTap: () => widget.navigate('consultations'),
                  ),
                  MetricCard(
                    icon: Icons.task_alt,
                    label: 'Resolved consultations',
                    value:
                        '${all.where((e) => e.text('status') == 'Resolved').length}',
                    onTap: () => widget.navigate('consultations'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SyncBanner(
                cache: s.data!.fromCache,
                pending: s.data!.pending,
                demo: widget.backend.demo,
              ),
              const SizedBox(height: 20),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Consultation inbox',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      all.isEmpty
                          ? 'No farmers have contacted you yet.'
                          : 'Reply to questions and resolve completed consultations.',
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => widget.navigate('consultations'),
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Open inbox'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }
    return StreamBuilder<SnapshotData<Profile>>(
      stream: staff,
      builder: (context, s) {
        if (s.hasError) return const LoadError();
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final all = s.data!.items, admin = role == Role.admin;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MetricGrid(
              children: [
                MetricCard(
                  icon: Icons.groups_outlined,
                  label: admin ? 'Registered users' : 'Assigned farmers',
                  value: '${all.length}',
                  onTap: () => widget.navigate('staff'),
                ),
                if (admin) ...[
                  MetricCard(
                    icon: Icons.hourglass_top,
                    label: 'Pending requests',
                    value:
                        '${all.where((p) => p.requestStatus == 'pending').length}',
                    onTap: () => widget.navigate('staff'),
                  ),
                  MetricCard(
                    icon: Icons.support_agent,
                    label: 'Approved advisors',
                    value: '${all.where((p) => p.role == Role.advisor).length}',
                    onTap: () => widget.navigate('staff'),
                  ),
                  MetricCard(
                    icon: Icons.person_pin_circle_outlined,
                    label: 'Facilitators',
                    value:
                        '${all.where((p) => p.role == Role.facilitator).length}',
                    onTap: () => widget.navigate('staff'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            SyncBanner(
              cache: s.data!.fromCache,
              pending: s.data!.pending,
              demo: widget.backend.demo,
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    admin ? 'Manage access' : 'Assist farmers',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    admin
                        ? 'Approve eligible staff and assign facilitators to farmer accounts.'
                        : 'Open an assigned farmer’s workspace to maintain farm, crop and irrigation records.',
                    style: const TextStyle(color: muted),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => widget.navigate('staff'),
                    child: Text(admin ? 'User management' : 'Assigned farmers'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          'Overview',
          '${u.role.label} workspace · ${u.district.isEmpty ? 'Pakistan' : u.district}',
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: forest,
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assalam-o-Alaikum, ${u.name.split(' ').first}!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 26,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      u.role == Role.farmer
                          ? 'Here’s what’s happening on your farm today.'
                          : 'Manage your agriculture support workspace.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                      ),
                    ),
                    if (u.requestStatus == 'pending') ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Your staff role request is awaiting approval.',
                        style: TextStyle(
                          color: Color(0xFFFFD895),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 15),
              const Icon(Icons.eco_rounded, color: Color(0xFF9BD1AA), size: 62),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (u.role != Role.farmer)
          roleSummary()
        else ...[
          MetricGrid(
            children: [
              metric(
                RecordKind.farms,
                'Total acreage',
                (r) => '${numberText(sumField(r, 'area'))} ac',
                'Across all farms',
              ),
              metric(
                RecordKind.crops,
                'Active crops',
                (r) =>
                    '${r.where((e) => ['Planned', 'Growing'].contains(e.text('status'))).length}',
              ),
              metric(
                RecordKind.irrigation,
                'Irrigation due',
                (r) => '${r.where((e) => isDue(e, DateTime.now())).length}',
                'Today or overdue',
              ),
              metric(
                RecordKind.water,
                'Water logged',
                (r) => '${numberText(sumField(r, 'litres'))} L',
                'All records',
              ),
            ],
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (c, b) {
              final first = WaterChart(
                stream: streams[RecordKind.water]!,
                demo: widget.backend.demo,
              );
              final second = SchedulePreview(
                stream: streams[RecordKind.irrigation]!,
                onTap: () => widget.navigate('irrigation'),
              );
              return b.maxWidth > 820
                  ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: first),
                      const SizedBox(width: 16),
                      Expanded(child: second),
                    ],
                  )
                  : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [first, const SizedBox(height: 15), second],
                  );
            },
          ),
          const SizedBox(height: 22),
          const Text(
            'Quick actions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => widget.navigate('farms'),
                icon: const Icon(Icons.add),
                label: const Text('Manage farms'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.navigate('water'),
                icon: const Icon(Icons.water_drop_outlined),
                label: const Text('Log water'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.navigate('expenses'),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Record finances'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.navigate('consultations'),
                icon: const Icon(Icons.support_agent),
                label: const Text('Ask an advisor'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class MetricGrid extends StatelessWidget {
  final List<Widget> children;
  const MetricGrid({super.key, required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final count =
          b.maxWidth >= 900
              ? 4
              : b.maxWidth >= 500
              ? 2
              : 1;
      final width = (b.maxWidth - (count - 1) * 12) / count;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children:
            children.map((w) => SizedBox(width: width, child: w)).toList(),
      );
    },
  );
}

class MetricCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final String? detail;
  final VoidCallback onTap;
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: green),
                ),
                const Spacer(),
                const Icon(Icons.arrow_outward, size: 17, color: muted),
              ],
            ),
            const SizedBox(height: 16),
            Text(label, style: const TextStyle(color: muted, fontSize: 13)),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 25,
                letterSpacing: -.4,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            Text(
              detail ?? 'View details',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class WaterChart extends StatelessWidget {
  final Stream<SnapshotData<Entry>> stream;
  final bool demo;
  const WaterChart({super.key, required this.stream, required this.demo});
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Water consumption',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Last seven days · litres',
          style: TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        StreamBuilder<SnapshotData<Entry>>(
          stream: stream,
          builder: (context, s) {
            if (s.hasError) return const Text('Water data unavailable.');
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final now = DateTime.now();
            final dates = List.generate(
              7,
              (i) => now.subtract(Duration(days: 6 - i)),
            );
            final values =
                dates
                    .map(
                      (d) => sumField(
                        s.data!.items.where(
                          (e) => e.text('date') == dayString(d),
                        ),
                        'litres',
                      ),
                    )
                    .toList();
            final highest = values.fold<double>(1, (a, b) => a > b ? a : b);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 178,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(
                      7,
                      (i) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  numberText(values[i]),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: muted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                height: 3 + values[i] / highest * 105,
                                decoration: BoxDecoration(
                                  color: values[i] > 0 ? green : mint,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                '${dates[i].day}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SyncBanner(
                  cache: s.data!.fromCache,
                  pending: s.data!.pending,
                  demo: demo,
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class SchedulePreview extends StatelessWidget {
  final Stream<SnapshotData<Entry>> stream;
  final VoidCallback onTap;
  const SchedulePreview({super.key, required this.stream, required this.onTap});
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Upcoming irrigation',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(onPressed: onTap, child: const Text('View all')),
          ],
        ),
        const SizedBox(height: 6),
        StreamBuilder<SnapshotData<Entry>>(
          stream: stream,
          builder: (context, s) {
            if (s.hasError) return const Text('Schedule unavailable.');
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list =
                s.data!.items
                    .where((e) => e.text('status') == 'Scheduled')
                    .toList()
                  ..sort((a, b) => a.text('date').compareTo(b.text('date')));
            if (list.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(17),
                child: Text(
                  'No scheduled irrigation. Add a plan to get started.',
                  style: TextStyle(color: muted),
                ),
              );
            }
            return Column(
              children:
                  list
                      .take(4)
                      .map(
                        (e) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: mint,
                            child: Icon(
                              Icons.water_drop_outlined,
                              color: green,
                            ),
                          ),
                          title: Text(
                            e.text('farmName'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${e.text('method')} · ${e.text('date')}',
                          ),
                          trailing:
                              isDue(e, DateTime.now())
                                  ? const StatusPill('Due')
                                  : null,
                          onTap: onTap,
                        ),
                      )
                      .toList(),
            );
          },
        ),
      ],
    ),
  );
}
