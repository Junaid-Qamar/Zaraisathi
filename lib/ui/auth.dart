import 'package:flutter/material.dart';
import '../core/models.dart';
import '../data/backend.dart';
import 'design.dart';

class AuthScreen extends StatefulWidget {
  final Backend backend;
  final bool complete;
  const AuthScreen({super.key, required this.backend, this.complete = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final district = TextEditingController();
  final phone = TextEditingController();
  bool signup = false, hidePassword = true, busy = false;
  Role request = Role.farmer;
  String? error;
  bool get creating => signup || widget.complete;
  @override
  void dispose() {
    for (final c in [email, password, name, district, phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.complete) {
        await widget.backend.completeProfile(
          name.text,
          district.text,
          phone.text,
          request,
        );
      } else if (signup) {
        await widget.backend.register(
          email.text.trim(),
          password.text,
          name.text.trim(),
          district.text.trim(),
          phone.text.trim(),
          request,
        );
      } else {
        await widget.backend.login(email.text.trim(), password.text);
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> reset() async {
    final c = TextEditingController(text: email.text);
    final value = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Reset password'),
            content: TextField(
              controller: c,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Account email'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: const Text('Send reset email'),
              ),
            ],
          ),
    );
    c.dispose();
    if (value == null || value.isEmpty) return;
    try {
      await widget.backend.resetPassword(value);
      if (mounted) {
        toast(context, 'If registered, you will receive a reset email.');
      }
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  Future<void> demoLogin(String role) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.backend.login('$role@demo.local', 'Demo1234!');
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    TextEditingController c,
    String label,
    IconData icon, {
    bool required = true,
    TextInputType? type,
    int max = 100,
  }) => TextFormField(
    controller: c,
    keyboardType: type,
    maxLength: max,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      counterText: '',
    ),
    validator:
        (v) => required && (v?.trim().isEmpty ?? true) ? 'Enter $label' : null,
  );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 900;
            final content = SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 46 : 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Brand(),
                        const SizedBox(height: 35),
                        Text(
                          widget.complete
                              ? 'Complete your profile'
                              : signup
                              ? 'Create your account'
                              : 'Welcome back',
                          style: const TextStyle(
                            fontSize: 33,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          creating
                              ? 'Set up your agriculture workspace.'
                              : 'Sign in to manage your farm and stay connected.',
                          style: const TextStyle(color: muted),
                        ),
                        const SizedBox(height: 25),
                        if (widget.backend.demo)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: SyncBanner(demo: true),
                          ),
                        if (creating) ...[
                          field(name, 'Full name', Icons.person_outline),
                          const SizedBox(height: 12),
                          field(
                            district,
                            'District',
                            Icons.location_on_outlined,
                          ),
                          const SizedBox(height: 12),
                          field(
                            phone,
                            'Phone (optional)',
                            Icons.phone_outlined,
                            required: false,
                            type: TextInputType.phone,
                            max: 25,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<Role>(
                            value: request,
                            decoration: const InputDecoration(
                              labelText: 'Account type',
                            ),
                            items:
                                [Role.farmer, Role.advisor, Role.facilitator]
                                    .map(
                                      (r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(r.label),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                busy
                                    ? null
                                    : (r) => setState(() => request = r!),
                          ),
                          if (request != Role.farmer)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Staff access requires administrator approval.',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                        if (!widget.complete) ...[
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email address',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator:
                                (v) =>
                                    (v == null ||
                                            !RegExp(
                                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                            ).hasMatch(v.trim()))
                                        ? 'Enter a valid email address'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: password,
                            obscureText: hidePassword,
                            autofillHints: [
                              creating
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip:
                                    hidePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                onPressed:
                                    () => setState(
                                      () => hidePassword = !hidePassword,
                                    ),
                                icon: Icon(
                                  hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator:
                                (v) =>
                                    (v?.length ?? 0) < (creating ? 8 : 1)
                                        ? 'Enter ${creating ? 'at least 8 characters' : 'your password'}'
                                        : null,
                          ),
                          if (!signup)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: busy ? null : reset,
                                child: const Text('Forgot password?'),
                              ),
                            ),
                        ],
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              error!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child:
                              busy
                                  ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : Text(
                                    widget.complete
                                        ? 'Save profile'
                                        : signup
                                        ? 'Create account'
                                        : 'Sign in',
                                  ),
                        ),
                        if (!widget.complete)
                          TextButton(
                            onPressed:
                                busy
                                    ? null
                                    : () => setState(() {
                                      signup = !signup;
                                      error = null;
                                    }),
                            child: Text(
                              signup
                                  ? 'Already have an account? Sign in'
                                  : 'New to ZaraiSaathi? Create an account',
                            ),
                          ),
                        if (widget.complete)
                          TextButton(
                            onPressed: widget.backend.logout,
                            child: const Text('Sign out'),
                          ),
                        if (widget.backend.demo && !creating) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Quick demo access',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                ['farmer', 'advisor', 'facilitator', 'admin']
                                    .map(
                                      (role) => OutlinedButton(
                                        onPressed:
                                            busy ? null : () => demoLogin(role),
                                        child: Text(parseRole(role).label),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
            return wide
                ? Row(
                  children: [
                    Expanded(
                      child: Container(
                        color: forest,
                        padding: const EdgeInsets.all(55),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 490),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.agriculture_rounded,
                                  size: 90,
                                  color: Color(0xFFB9DFBC),
                                ),
                                const SizedBox(height: 35),
                                const Text(
                                  'Grow smarter.\nFarm with confidence.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 46,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'A connected workspace for Pakistan’s farmers, advisors and village facilitators.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 18,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 35),
                                for (final feature in [
                                  'Manage farms and crops',
                                  'Plan irrigation and track water',
                                  'Get help from agriculture advisors',
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 13),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline,
                                          color: Color(0xFFB9DFBC),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            feature,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                            ),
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
                    ),
                    Expanded(child: Center(child: content)),
                  ],
                )
                : Center(child: content);
          },
        ),
      ),
    );
  }
}
