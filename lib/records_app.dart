import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/models.dart';
import 'data/backend.dart';
import 'data/demo_backend.dart';
import 'data/firebase_backend.dart';
import 'firebase_options.dart';
import 'ui/auth.dart';
import 'ui/design.dart';
import 'ui/shell.dart';

Future<void> runRecordsApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Startup());
}

class Startup extends StatefulWidget {
  const Startup({super.key});
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  late Future<Backend> backend;
  @override
  void initState() {
    super.initState();
    backend = initialize();
  }

  Future<Backend> initialize() async {
    if (const bool.fromEnvironment('DEMO_MODE')) {
      return DemoBackend(await SharedPreferences.getInstance());
    }
    final options = DefaultFirebaseOptions.currentPlatform;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
    final b = FirebaseBackend();
    await b.initialize();
    return b;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle:
        (context) => AppLocalizations.of(context)?.appTitle ?? 'ZaraiSaathi',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('en')],
    home: FutureBuilder<Backend>(
      future: backend,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 550),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Brand(),
                      const SizedBox(height: 25),
                      const Text(
                        'Setup required',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Connect this project to Firebase using the setup guide, or run it explicitly in demo mode.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 13),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => setState(() => backend = initialize()),
                        child: const Text('Retry setup'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) return const Splash();
        return SessionGate(backend: snapshot.data!);
      },
    ),
  );
}

class Splash extends StatelessWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: forest,
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Brand(light: true),
            SizedBox(height: 30),
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SessionGate extends StatefulWidget {
  final Backend backend;
  const SessionGate({super.key, required this.backend});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late Stream<String?> session;
  String? priorUid;
  Stream<Profile?>? profile;
  @override
  void initState() {
    super.initState();
    session = widget.backend.session;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: session,
    builder: (context, s) {
      if (s.hasError) {
        return Scaffold(body: Center(child: Text(friendlyError(s.error!))));
      }
      if (s.connectionState == ConnectionState.waiting) return const Splash();
      final uid = s.data;
      if (uid == null) {
        priorUid = null;
        profile = null;
        return AuthScreen(backend: widget.backend);
      }
      if (uid != priorUid) {
        priorUid = uid;
        profile = widget.backend.profile(uid);
      }
      return StreamBuilder<Profile?>(
        stream: profile,
        key: ValueKey(uid),
        builder: (context, p) {
          if (p.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load your profile.'),
                      const SizedBox(height: 10),
                      Text(friendlyError(p.error!)),
                      TextButton(
                        onPressed: widget.backend.logout,
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          if (p.connectionState == ConnectionState.waiting) {
            return const Splash();
          }
          final user = p.data;
          if (user == null) {
            return AuthScreen(backend: widget.backend, complete: true);
          }
          return AppShell(
            key: ValueKey('${user.id}-${user.role.name}'),
            backend: widget.backend,
            user: user,
          );
        },
      );
    },
  );
}
