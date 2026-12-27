import 'dart:async';
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../data/backend.dart';
import '../data/firebase_backend.dart';
import 'consultations.dart';
import 'dashboard.dart';
import 'design.dart';
import 'records.dart';
import 'staff.dart';

class Destination {
  final String id, label;
  final IconData icon;
  const Destination(this.id, this.label, this.icon);
}

const home = Destination('home', 'Overview', Icons.dashboard_outlined);
const advisor = Destination(
  'consultations',
  'Advisor support',
  Icons.forum_outlined,
);
const profileDest = Destination('profile', 'My profile', Icons.person_outline);
const about = Destination('about', 'About', Icons.info_outline);

class AppShell extends StatefulWidget {
  final Backend backend;
  final Profile user;
  const AppShell({super.key, required this.backend, required this.user});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final scaffold = GlobalKey<ScaffoldState>();
  String page = 'home';
  StreamSubscription<String>? errorSubscription;
  Profile get user => widget.user;
  List<Destination> get destinations => [
    home,
    if (user.role == Role.farmer) ...[
      ...RecordKind.values.map(
        (k) => Destination(k.name, k.label, kindIcon(k)),
      ),
      advisor,
    ],
    if (user.role == Role.advisor)
      const Destination('consultations', 'Consultations', Icons.forum_outlined),
    if (user.role == Role.admin)
      const Destination('staff', 'User management', Icons.groups_outlined),
    if (user.role == Role.facilitator)
      const Destination('staff', 'Assigned farmers', Icons.group_outlined),
    profileDest,
    about,
  ];
  List<Destination> get bottom =>
      user.role == Role.farmer
          ? [
            home,
            const Destination('farms', 'Farms', Icons.landscape_outlined),
            const Destination('crops', 'Crops', Icons.grass),
            const Destination(
              'irrigation',
              'Irrigation',
              Icons.water_drop_outlined,
            ),
            const Destination('more', 'More', Icons.menu),
          ]
          : [
            home,
            destinations[1],
            profileDest,
            const Destination('more', 'More', Icons.menu),
          ];
  @override
  void initState() {
    super.initState();
    final backend = widget.backend;
    if (backend is FirebaseBackend) {
      errorSubscription = backend.writeErrors.stream.listen((error) {
        if (mounted) toast(context, error);
      });
    }
  }

  @override
  void dispose() {
    errorSubscription?.cancel();
    super.dispose();
  }

  void go(String id) {
    setState(() => page = id);
  }

  Future<void> signout() async {
    if (await confirm(
      context,
      'Sign out?',
      'You can sign in again to access your records.',
      action: 'Sign out',
    )) {
      try {
        await widget.backend.logout();
      } catch (e) {
        if (mounted) toast(context, friendlyError(e));
      }
    }
  }

  Widget nav({required bool drawer}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(19, 24, 15, 21),
        child: Brand(compact: true),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                child: Text(initial(user.name)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      user.role.label,
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          children:
              destinations
                  .map(
                    (d) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                        selected: page == d.id,
                        selectedTileColor: mint,
                        selectedColor: forest,
                        leading: Icon(d.icon, size: 22),
                        title: Text(
                          d.label,
                          style: TextStyle(
                            fontWeight:
                                page == d.id
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        onTap: () {
                          go(d.id);
                          if (drawer) Navigator.pop(context);
                        },
                      ),
                    ),
                  )
                  .toList(),
        ),
      ),
      const Divider(indent: 16, endIndent: 16),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 15),
        child: ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: signout,
        ),
      ),
    ],
  );
  Widget content() {
    if (page == 'home') {
      return DashboardPage(backend: widget.backend, user: user, navigate: go);
    }
    if (page == 'consultations') {
      return ConsultationsPage(backend: widget.backend, user: user);
    }
    if (page == 'staff') return StaffPage(backend: widget.backend, user: user);
    if (page == 'profile') {
      return ProfilePage(backend: widget.backend, user: user);
    }
    if (page == 'about') return const AboutPage();
    final kind = RecordKind.values.where((k) => k.name == page);
    if (kind.isNotEmpty && user.role == Role.farmer) {
      return RecordsPage(
        key: ValueKey(page),
        backend: widget.backend,
        owner: user.id,
        kind: kind.first,
      );
    }
    return DashboardPage(backend: widget.backend, user: user, navigate: go);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final desktop = b.maxWidth >= 980;
      final current = destinations.firstWhere(
        (d) => d.id == page,
        orElse: () => home,
      );
      final selected = bottom.indexWhere((d) => d.id == page);
      final body = Column(
        children: [
          if (widget.backend.demo)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFF0D5),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              child: const Text(
                'DEMO MODE • No live Firebase connection',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF815B19),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              key: PageStorageKey('scroll-$page'),
              padding: EdgeInsets.all(desktop ? 27 : 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1260),
                  child: KeyedSubtree(key: ValueKey(page), child: content()),
                ),
              ),
            ),
          ),
        ],
      );
      return Scaffold(
        key: scaffold,
        appBar: AppBar(
          automaticallyImplyLeading: !desktop,
          title: Text(
            current.label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
          ),
          actions: [
            if (desktop)
              Padding(
                padding: const EdgeInsets.only(right: 17),
                child: Center(
                  child: Text(
                    dayString(DateTime.now()),
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                ),
              ),
            IconButton(
              tooltip: 'My profile',
              onPressed: () => go('profile'),
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: mint,
                child: Text(
                  initial(user.name),
                  style: const TextStyle(color: green, fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
        drawer:
            desktop
                ? null
                : Drawer(
                  backgroundColor: Colors.white,
                  child: SafeArea(child: nav(drawer: true)),
                ),
        body:
            desktop
                ? Row(
                  children: [
                    SizedBox(
                      width: 248,
                      child: ColoredBox(
                        color: Colors.white,
                        child: nav(drawer: false),
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                )
                : body,
        bottomNavigationBar:
            desktop
                ? null
                : NavigationBar(
                  selectedIndex: selected < 0 ? bottom.length - 1 : selected,
                  onDestinationSelected: (i) {
                    if (bottom[i].id == 'more') {
                      scaffold.currentState?.openDrawer();
                    } else {
                      go(bottom[i].id);
                    }
                  },
                  destinations:
                      bottom
                          .map(
                            (d) => NavigationDestination(
                              icon: Icon(d.icon),
                              label: d.label,
                            ),
                          )
                          .toList(),
                ),
      );
    },
  );
}

class ProfilePage extends StatefulWidget {
  final Backend backend;
  final Profile user;
  const ProfilePage({super.key, required this.backend, required this.user});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final form = GlobalKey<FormState>();
  late TextEditingController name, district, phone;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.user.name);
    district = TextEditingController(text: widget.user.district);
    phone = TextEditingController(text: widget.user.phone);
  }

  @override
  void dispose() {
    name.dispose();
    district.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.backend.updateProfile(
        widget.user,
        name.text,
        district.text,
        phone.text,
      );
      if (mounted) toast(context, 'Profile updated.');
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionHeading(
        'My profile',
        'Manage your account and contact details.',
      ),
      const SizedBox(height: 20),
      Panel(
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 29,
                    backgroundColor: mint,
                    child: Text(
                      initial(widget.user.name),
                      style: const TextStyle(
                        color: forest,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          widget.user.email,
                          style: const TextStyle(color: muted),
                        ),
                        const SizedBox(height: 7),
                        StatusPill(widget.user.role.label),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (widget.user.requestStatus != 'none')
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Text(
                    'Staff request: ${widget.user.requestedRole.label} · ${widget.user.requestStatus}',
                    style: const TextStyle(color: muted),
                  ),
                ),
              TextFormField(
                controller: name,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  counterText: '',
                ),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: district,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'District',
                  counterText: '',
                ),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                maxLength: 25,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Saving…' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading('About ZaraiSaathi', 'Smart Farming, Better Future.'),
      SizedBox(height: 20),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Brand(),
            SizedBox(height: 20),
            Text(
              'A smarter way to manage agriculture',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 9),
            Text(
              'ZaraiSaathi connects farmers, agriculture advisors, village facilitators and administrators across Pakistan. Manage farms, crops, irrigation, water use, finances and activity records in one place.',
            ),
            SizedBox(height: 18),
            Text(
              'Offline support',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text(
              'Previously loaded Firestore records are available from the local cache. Changes to records are queued for synchronization when the connection returns. Sign-in, staff approvals and photo uploads need internet access. On web, use persistent caching only on a trusted device.',
            ),
            SizedBox(height: 18),
            Text(
              'Version 1.0.1 · University Mobile Application Development project',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}
