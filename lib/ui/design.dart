import 'package:flutter/material.dart';
import '../core/models.dart';

const forest = Color(0xFF174D37);
const green = Color(0xFF24734B);
const mint = Color(0xFFE7F3EA);
const canvas = Color(0xFFF5F7F4);
const ink = Color(0xFF172D24);
const muted = Color(0xFF63746B);
const line = Color(0xFFE2E8E2);

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: Brightness.light,
    primary: green,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.7),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: green,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mint,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    dividerTheme: const DividerThemeData(color: line, thickness: 1),
  );
}

class Brand extends StatelessWidget {
  final bool light;
  final bool compact;
  const Brand({super.key, this.light = false, this.compact = false});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 42 : 50,
          height: compact ? 42 : 50,
          decoration: BoxDecoration(
            color: light ? Colors.white.withValues(alpha: .14) : mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(
            'assets/logo.png',
            fit: BoxFit.contain,
            errorBuilder:
                (_, __, ___) => Icon(
                  Icons.eco_rounded,
                  color: light ? Colors.white : green,
                  size: 30,
                ),
          ),
        ),
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ZaraiSaathi',
                style: TextStyle(
                  fontSize: compact ? 19 : 23,
                  fontWeight: FontWeight.w800,
                  color: light ? Colors.white : forest,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Smart Farming, Better Future.',
                style: TextStyle(
                  fontSize: 11,
                  color: light ? Colors.white70 : muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? action;
  const SectionHeading(this.title, this.subtitle, {super.key, this.action});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 590;
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: ink,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(subtitle, style: const TextStyle(color: muted, fontSize: 14)),
        ],
      );
      return narrow
          ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (action != null) ...[const SizedBox(height: 15), action!],
            ],
          )
          : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [Expanded(child: text), if (action != null) action!],
          );
    },
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) =>
      Card(child: Padding(padding: padding, child: child));
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final Widget? action;
  const EmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    required this.message,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Panel(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 29,
              backgroundColor: mint,
              child: Icon(icon, size: 30, color: green),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(color: muted),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    ),
  );
}

class LoadError extends StatelessWidget {
  const LoadError({super.key});
  @override
  Widget build(BuildContext context) => const EmptyState(
    icon: Icons.cloud_off_outlined,
    title: 'Unable to load data',
    message:
        'Check your connection and account access. Reopen this section to retry.',
  );
}

class SyncBanner extends StatelessWidget {
  final bool pending, cache, demo;
  const SyncBanner({
    super.key,
    this.pending = false,
    this.cache = false,
    this.demo = false,
  });
  @override
  Widget build(BuildContext context) {
    final label =
        demo
            ? 'Demo mode · local data'
            : pending
            ? 'Saved locally · waiting to sync'
            : cache
            ? 'Showing cached data · connection may be unavailable'
            : 'Synced with Firebase';
    return Row(
      children: [
        Icon(
          demo
              ? Icons.science_outlined
              : pending || cache
              ? Icons.cloud_off_outlined
              : Icons.cloud_done_outlined,
          size: 17,
          color: pending || cache ? const Color(0xFF9B671D) : green,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  final String value;
  const StatusPill(this.value, {super.key});
  @override
  Widget build(BuildContext context) {
    final positive = [
      'Growing',
      'Completed',
      'Resolved',
      'Income',
      'Approved',
      'Open',
    ].contains(value);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: positive ? mint : const Color(0xFFFFF1DC),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: positive ? forest : const Color(0xFF8B5B16),
        ),
      ),
    );
  }
}

IconData kindIcon(RecordKind kind) => switch (kind) {
  RecordKind.farms => Icons.landscape_outlined,
  RecordKind.crops => Icons.grass,
  RecordKind.irrigation => Icons.water_drop_outlined,
  RecordKind.water => Icons.water_outlined,
  RecordKind.expenses => Icons.account_balance_wallet_outlined,
  RecordKind.activities => Icons.fact_check_outlined,
};

String initial(String name) =>
    name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
String numberText(num number) =>
    number.toStringAsFixed(number % 1 == 0 ? 0 : 1);
void toast(BuildContext context, String label) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(label), behavior: SnackBarBehavior.floating),
    );

Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String action = 'Confirm',
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style:
                    danger
                        ? FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                        )
                        : null,
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
    ) ??
    false;
