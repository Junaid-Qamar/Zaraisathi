enum Role { farmer, advisor, facilitator, admin }

extension RoleLabel on Role {
  String get label => switch (this) {
    Role.farmer => 'Farmer',
    Role.advisor => 'Agriculture advisor',
    Role.facilitator => 'Village facilitator',
    Role.admin => 'Administrator',
  };
}

Role parseRole(dynamic value) => Role.values.firstWhere(
  (role) => role.name == value,
  orElse: () => Role.farmer,
);

class Profile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String district;
  final Role role;
  final Role requestedRole;
  final String facilitatorId;
  final String requestStatus;
  const Profile({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.district = '',
    this.role = Role.farmer,
    this.requestedRole = Role.farmer,
    this.facilitatorId = '',
    this.requestStatus = 'none',
  });
  factory Profile.fromMap(String id, Map<String, dynamic> map) => Profile(
    id: id,
    name: map['name'] as String? ?? '',
    email: map['email'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    district: map['district'] as String? ?? '',
    role: parseRole(map['role']),
    requestedRole: parseRole(map['requestedRole']),
    facilitatorId: map['facilitatorId'] as String? ?? '',
    requestStatus: map['requestStatus'] as String? ?? 'none',
  );
  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'phone': phone,
    'district': district,
    'role': role.name,
    'requestedRole': requestedRole.name,
    'facilitatorId': facilitatorId,
    'requestStatus': requestStatus,
  };
}

class Entry {
  final String id;
  final Map<String, dynamic> data;
  const Entry(this.id, this.data);
  String text(String key, [String fallback = '']) =>
      data[key]?.toString() ?? fallback;
  double number(String key) {
    final raw = data[key];
    return raw is num ? raw.toDouble() : double.tryParse(text(key)) ?? 0;
  }

  DateTime? date(String key) {
    final raw = data[key];
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}

enum RecordKind { farms, crops, irrigation, water, expenses, activities }

extension RecordKindProperties on RecordKind {
  String get label => switch (this) {
    RecordKind.farms => 'Farms',
    RecordKind.crops => 'Crops',
    RecordKind.irrigation => 'Irrigation',
    RecordKind.water => 'Water usage',
    RecordKind.expenses => 'Finances',
    RecordKind.activities => 'Activity records',
  };
  String get singular => switch (this) {
    RecordKind.farms => 'farm',
    RecordKind.crops => 'crop',
    RecordKind.irrigation => 'irrigation schedule',
    RecordKind.water => 'water log',
    RecordKind.expenses => 'transaction',
    RecordKind.activities => 'activity',
  };
  String get titleField => switch (this) {
    RecordKind.farms || RecordKind.crops => 'name',
    RecordKind.irrigation || RecordKind.water => 'method',
    RecordKind.expenses || RecordKind.activities => 'title',
  };
}

class SnapshotData<T> {
  final List<T> items;
  final bool fromCache;
  final bool pending;
  const SnapshotData(
    this.items, {
    this.fromCache = false,
    this.pending = false,
  });
}

String dayString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

bool isDue(Entry entry, DateTime now) {
  final date = entry.date('date');
  return entry.text('status') == 'Scheduled' &&
      date != null &&
      dayString(date).compareTo(dayString(now)) <= 0;
}

double sumField(Iterable<Entry> entries, String field) =>
    entries.fold(0.0, (total, entry) => total + entry.number(field));

double netIncome(Iterable<Entry> entries) => entries.fold(
  0.0,
  (value, entry) =>
      value +
      entry.number('amount') * (entry.text('type') == 'Income' ? 1 : -1),
);
