// Runs without Flutter packages: dart tools/domain_smoke.dart
// Standalone command-line check intentionally imports source and prints results.
// ignore_for_file: avoid_relative_lib_imports, avoid_print
import '../lib/core/models.dart';

void check(bool assertion, String name) {
  if (!assertion) throw StateError('FAIL: $name');
  print('PASS: $name');
}

void main() {
  final today = DateTime(2026, 12, 27);
  final rows = [
    const Entry('a', {'amount': 12000, 'type': 'Income'}),
    const Entry('b', {'amount': 3500, 'type': 'Expense'}),
  ];
  check(netIncome(rows) == 8500, 'net income');
  check(sumField(rows, 'amount') == 15500, 'numeric sums');
  check(
    const Entry('id', {'amount': '12.5'}).number('amount') == 12.5,
    'legacy numeric values',
  );
  check(dayString(today) == '2026-12-27', 'ISO date');
  check(
    isDue(
      const Entry('a', {'date': '2026-12-27', 'status': 'Scheduled'}),
      today,
    ),
    'today irrigation due',
  );
  check(
    !isDue(
      const Entry('a', {'date': '2026-12-28', 'status': 'Scheduled'}),
      today,
    ),
    'future irrigation not due',
  );
  check(
    !isDue(
      const Entry('a', {'date': '2026-12-26', 'status': 'Completed'}),
      today,
    ),
    'completed irrigation not due',
  );
  check(parseRole('not-a-role') == Role.farmer, 'unknown role safe default');
  final profile = Profile.fromMap('farmer', {
    'name': 'Ali',
    'email': 'ali@example.test',
    'role': 'farmer',
    'requestedRole': 'advisor',
    'requestStatus': 'pending',
  });
  check(
    profile.role == Role.farmer && profile.requestedRole == Role.advisor,
    'role separate from request',
  );
  check(profile.toMap()['role'] == 'farmer', 'profile mapping');
  print('10 domain checks passed.');
}
