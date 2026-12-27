import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models.dart';
import 'backend.dart';

/// Explicit, offline-only preview. No real account or credentials are created.
class DemoBackend implements Backend {
  final SharedPreferences prefs;
  final _changes = StreamController<void>.broadcast();
  final _sessions = StreamController<String?>.broadcast();
  final Map<String, Profile> _profiles = {};
  final Map<String, Map<String, dynamic>> _data = {};
  final Map<String, Map<String, dynamic>> _threads = {};
  final Map<String, List<Map<String, dynamic>>> _messages = {};
  String? _uid;
  int _counter = 0;
  String _newId() => '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
  DemoBackend(this.prefs) {
    final saved = prefs.getString('zs_demo_v1');
    if (saved == null) {
      _seed();
    } else {
      try {
        final json = jsonDecode(saved) as Map<String, dynamic>;
        (json['profiles'] as Map<String, dynamic>).forEach((key, value) {
          _profiles[key] = Profile.fromMap(
            key,
            Map<String, dynamic>.from(value as Map),
          );
        });
        (json['records'] as Map<String, dynamic>).forEach((key, value) {
          _data[key] = Map<String, dynamic>.from(value as Map);
        });
        (json['threads'] as Map<String, dynamic>).forEach((key, value) {
          _threads[key] = Map<String, dynamic>.from(value as Map);
        });
        (json['messages'] as Map<String, dynamic>).forEach((key, value) {
          _messages[key] =
              (value as List)
                  .map((v) => Map<String, dynamic>.from(v as Map))
                  .toList();
        });
      } catch (_) {
        _profiles.clear();
        _data.clear();
        _threads.clear();
        _messages.clear();
        _seed();
      }
    }
    _uid = prefs.getString('zs_demo_session');
    if (!_profiles.containsKey(_uid)) _uid = null;
  }
  void _seed() {
    _profiles['farmer'] = const Profile(
      id: 'farmer',
      name: 'Ali Hassan',
      email: 'farmer@demo.local',
      district: 'Sahiwal',
      phone: '0300 0000000',
      facilitatorId: 'facilitator',
    );
    _profiles['advisor'] = const Profile(
      id: 'advisor',
      name: 'Dr. Ayesha Khan',
      email: 'advisor@demo.local',
      district: 'Sahiwal',
      role: Role.advisor,
    );
    _profiles['facilitator'] = const Profile(
      id: 'facilitator',
      name: 'Usman Malik',
      email: 'facilitator@demo.local',
      district: 'Sahiwal',
      role: Role.facilitator,
    );
    _profiles['admin'] = const Profile(
      id: 'admin',
      name: 'Project Administrator',
      email: 'admin@demo.local',
      district: 'Lahore',
      role: Role.admin,
    );
    _profiles['pending'] = const Profile(
      id: 'pending',
      name: 'Hina Ahmed',
      email: 'pending@demo.local',
      district: 'Multan',
      requestedRole: Role.advisor,
      requestStatus: 'pending',
    );
    final today = DateTime.now();
    void add(RecordKind kind, String id, Map<String, dynamic> row) {
      _data['farmer/${kind.name}/$id'] = {
        ...row,
        'updatedAt': today.toIso8601String(),
      };
    }

    add(RecordKind.farms, 'farm1', {
      'name': 'Green Valley Farm',
      'area': 12.0,
      'district': 'Sahiwal',
      'village': 'Chak 87',
      'notes': 'Family farm',
    });
    add(RecordKind.farms, 'farm2', {
      'name': 'Canal Side Plot',
      'area': 5.5,
      'district': 'Sahiwal',
      'village': 'Chak 90',
      'notes': '',
    });
    add(RecordKind.crops, 'crop1', {
      'name': 'Wheat',
      'farmId': 'farm1',
      'farmName': 'Green Valley Farm',
      'area': 8.0,
      'season': 'Rabi',
      'date': dayString(today.subtract(const Duration(days: 16))),
      'status': 'Growing',
      'notes': '',
    });
    add(RecordKind.crops, 'crop2', {
      'name': 'Potato',
      'farmId': 'farm2',
      'farmName': 'Canal Side Plot',
      'area': 4.0,
      'season': 'Rabi',
      'date': dayString(today.subtract(const Duration(days: 22))),
      'status': 'Growing',
      'notes': '',
    });
    add(RecordKind.irrigation, 'ir1', {
      'farmId': 'farm1',
      'farmName': 'Green Valley Farm',
      'method': 'Canal',
      'date': dayString(today),
      'litres': 2500.0,
      'status': 'Scheduled',
      'notes': 'Morning irrigation',
    });
    add(RecordKind.water, 'w1', {
      'farmId': 'farm1',
      'farmName': 'Green Valley Farm',
      'method': 'Canal',
      'date': dayString(today.subtract(const Duration(days: 1))),
      'litres': 1800.0,
      'notes': '',
    });
    add(RecordKind.water, 'w2', {
      'farmId': 'farm2',
      'farmName': 'Canal Side Plot',
      'method': 'Tube well',
      'date': dayString(today),
      'litres': 950.0,
      'notes': '',
    });
    add(RecordKind.expenses, 'e1', {
      'title': 'Wheat seeds',
      'farmId': 'farm1',
      'farmName': 'Green Valley Farm',
      'amount': 12500.0,
      'type': 'Expense',
      'date': dayString(today),
      'notes': '',
    });
    add(RecordKind.expenses, 'e2', {
      'title': 'Vegetable sale',
      'farmId': 'farm2',
      'farmName': 'Canal Side Plot',
      'amount': 22000.0,
      'type': 'Income',
      'date': dayString(today),
      'notes': '',
    });
    add(RecordKind.activities, 'a1', {
      'title': 'Soil preparation',
      'farmId': 'farm1',
      'farmName': 'Green Valley Farm',
      'date': dayString(today),
      'category': 'Land preparation',
      'notes': 'Completed ploughing.',
    });
    _threads['thread1'] = {
      'farmerId': 'farmer',
      'farmerName': 'Ali Hassan',
      'advisorId': 'advisor',
      'advisorName': 'Dr. Ayesha Khan',
      'subject': 'Wheat leaf yellowing',
      'status': 'Open',
      'updatedAt': today.toIso8601String(),
    };
    _messages['thread1'] = [
      {
        'id': 'm1',
        'senderId': 'farmer',
        'text': 'Some wheat leaves are turning yellow. What should I check?',
        'createdAt': today.toIso8601String(),
      },
    ];
  }

  Future<void> _persist() async {
    _changes.add(null);
    await prefs.setString(
      'zs_demo_v1',
      jsonEncode({
        'profiles': _profiles.map((k, v) => MapEntry(k, v.toMap())),
        'records': _data,
        'threads': _threads,
        'messages': _messages,
      }),
    );
  }

  // Flutter may subscribe to the same query from a metric, chart, and
  // responsive layout. Give each subscriber its own current snapshot and
  // lifecycle, rather than returning a single-subscription async generator.
  Stream<T> _observe<T, E>(Stream<E> changes, T Function() read) =>
      Stream<T>.multi((listener) {
        void publish() {
          try {
            listener.add(read());
          } catch (error, stack) {
            listener.addError(error, stack);
          }
        }

        final subscription = changes.listen(
          (_) => publish(),
          onError: listener.addError,
          onDone: listener.close,
        );
        listener.onCancel = subscription.cancel;
        publish();
      }, isBroadcast: true);

  Stream<T> _watch<T>(T Function() read) => _observe(_changes.stream, read);

  @override
  bool get demo => true;
  @override
  String? get currentEmail => _profiles[_uid]?.email;
  @override
  Stream<String?> get session => _observe(_sessions.stream, () => _uid);

  @override
  Stream<Profile?> profile(String uid) => _watch(() => _profiles[uid]);
  Future<void> _setSession(String? uid) async {
    _uid = uid;
    _sessions.add(uid);
    if (uid == null) {
      await prefs.remove('zs_demo_session');
    } else {
      await prefs.setString('zs_demo_session', uid);
    }
  }

  @override
  Future<void> login(String email, String password) async {
    if (password != 'Demo1234!') {
      throw StateError('Use Demo1234! for preview accounts.');
    }
    final matches = _profiles.values.where((p) => p.email == email.trim());
    if (matches.isEmpty) throw StateError('Choose a listed demo account.');
    await _setSession(matches.first.id);
  }

  @override
  Future<void> register(
    String email,
    String password,
    String name,
    String district,
    String phone,
    Role requestedRole,
  ) async {
    if (password != 'Demo1234!') {
      throw StateError(
        'Use Demo1234! for demo registration. No real account is created.',
      );
    }
    if (_profiles.values.any((p) => p.email == email)) {
      throw StateError('This demo email already exists.');
    }
    final id = _newId();
    _profiles[id] = Profile(
      id: id,
      name: name,
      email: email,
      district: district,
      phone: phone,
      requestedRole: requestedRole,
      requestStatus: requestedRole == Role.farmer ? 'none' : 'pending',
    );
    await _persist();
    await _setSession(id);
  }

  @override
  Future<void> completeProfile(
    String name,
    String district,
    String phone,
    Role role,
  ) async {}
  @override
  Future<void> resetPassword(String email) async =>
      throw StateError('Demo accounts use Demo1234!. No email is sent.');
  @override
  Future<void> logout() => _setSession(null);
  void _checkOwner(String owner) {
    final actor = _profiles[_uid];
    if (actor?.id != owner &&
        !(actor?.role == Role.facilitator &&
            _profiles[owner]?.facilitatorId == actor?.id)) {
      throw StateError('This record is not accessible.');
    }
  }

  @override
  Future<void> updateProfile(
    Profile profile,
    String name,
    String district,
    String phone,
  ) async {
    if (_uid != profile.id) throw StateError('Access denied.');
    _profiles[profile.id] = Profile.fromMap(profile.id, {
      ...profile.toMap(),
      'name': name,
      'district': district,
      'phone': phone,
    });
    await _persist();
  }

  @override
  Stream<SnapshotData<Entry>> records(String owner, RecordKind kind) {
    _checkOwner(owner);
    return _watch(() {
      final prefix = '$owner/${kind.name}/';
      final values =
          _data.entries
              .where((e) => e.key.startsWith(prefix))
              .map(
                (e) => Entry(
                  e.key.substring(prefix.length),
                  Map<String, dynamic>.from(e.value),
                ),
              )
              .toList();
      values.sort((a, b) => b.text('updatedAt').compareTo(a.text('updatedAt')));
      return SnapshotData(values);
    });
  }

  @override
  Future<void> saveRecord(
    String owner,
    RecordKind kind,
    Map<String, dynamic> data, {
    String? id,
  }) async {
    _checkOwner(owner);
    final key = '$owner/${kind.name}/${id ?? _newId()}';
    _data[key] = {
      ...?_data[key],
      ...data,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await _persist();
  }

  @override
  Future<void> deleteRecord(String owner, RecordKind kind, String id) async {
    _checkOwner(owner);
    _data.remove('$owner/${kind.name}/$id');
    await _persist();
  }

  @override
  Future<String> uploadPhoto(
    String owner,
    Uint8List data,
    String mimeType,
  ) async {
    _checkOwner(owner);
    if (data.length > 5 * 1024 * 1024) {
      throw StateError('Image must be under 5 MB.');
    }
    final path = 'zs_demo_photo_${_newId()}';
    await prefs.setString(path, base64Encode(data));
    return path;
  }

  @override
  Future<Uint8List?> loadPhoto(String path) async {
    final value = prefs.getString(path);
    return value == null ? null : base64Decode(value);
  }

  @override
  Stream<SnapshotData<Profile>> users({String? facilitatorId}) {
    return _watch(() {
      final actor = _profiles[_uid];
      if (actor?.role != Role.admin &&
          !(actor?.role == Role.facilitator && facilitatorId == _uid)) {
        throw StateError('Access denied.');
      }
      return SnapshotData(
        _profiles.values
            .where(
              (p) => facilitatorId == null || p.facilitatorId == facilitatorId,
            )
            .toList(),
      );
    });
  }

  @override
  Stream<SnapshotData<Entry>> advisors() => _watch(
    () => SnapshotData(
      _profiles.values
          .where((p) => p.role == Role.advisor)
          .map(
            (p) => Entry(p.id, {
              'name': p.name,
              'district': p.district,
              'role': 'advisor',
            }),
          )
          .toList(),
    ),
  );
  void _admin() {
    if (_profiles[_uid]?.role != Role.admin) {
      throw StateError('Administrator required.');
    }
  }

  @override
  Future<void> setRole(Profile target, Role role, String requestStatus) async {
    _admin();
    if (target.id == _uid || role == Role.admin || target.role == Role.admin) {
      throw StateError('Cannot change administrator accounts.');
    }
    _profiles[target.id] = Profile.fromMap(target.id, {
      ...target.toMap(),
      'role': role.name,
      'requestStatus': requestStatus,
      if (role != Role.farmer) 'facilitatorId': '',
    });
    await _persist();
  }

  @override
  Future<void> assignFacilitator(Profile farmer, String facilitatorId) async {
    _admin();
    _profiles[farmer.id] = Profile.fromMap(farmer.id, {
      ...farmer.toMap(),
      'facilitatorId': facilitatorId,
    });
    await _persist();
  }

  @override
  Stream<SnapshotData<Entry>> consultations(Profile user) => _watch(
    () => SnapshotData(
      _threads.entries
          .where(
            (e) =>
                user.role == Role.advisor
                    ? e.value['advisorId'] == user.id
                    : e.value['farmerId'] == user.id,
          )
          .map((e) => Entry(e.key, Map<String, dynamic>.from(e.value)))
          .toList(),
    ),
  );
  @override
  Future<void> createConsultation(
    Profile user,
    String advisorId,
    String advisorName,
    String subject,
    String message,
  ) async {
    if (user.id != _uid ||
        user.role != Role.farmer ||
        _profiles[advisorId]?.role != Role.advisor) {
      throw StateError('Access denied.');
    }
    final id = _newId();
    _threads[id] = {
      'farmerId': user.id,
      'farmerName': user.name,
      'advisorId': advisorId,
      'advisorName': advisorName,
      'subject': subject,
      'status': 'Open',
      'updatedAt': DateTime.now().toIso8601String(),
    };
    _messages[id] = [
      {
        'id': _newId(),
        'senderId': user.id,
        'text': message,
        'createdAt': DateTime.now().toIso8601String(),
      },
    ];
    await _persist();
  }

  void _checkThread(String id) {
    final t = _threads[id];
    if (t == null || (t['farmerId'] != _uid && t['advisorId'] != _uid)) {
      throw StateError('Access denied.');
    }
  }

  @override
  Stream<SnapshotData<Entry>> messages(String consultationId) {
    _checkThread(consultationId);
    return _watch(
      () => SnapshotData(
        (_messages[consultationId] ?? [])
            .map((m) => Entry(m['id'] as String, m))
            .toList(),
      ),
    );
  }

  @override
  Future<void> sendMessage(
    Profile user,
    String consultationId,
    String text,
  ) async {
    _checkThread(consultationId);
    if (_threads[consultationId]?['status'] != 'Open') {
      throw StateError('This conversation is closed.');
    }
    _messages[consultationId]!.add({
      'id': _newId(),
      'senderId': user.id,
      'text': text,
      'createdAt': DateTime.now().toIso8601String(),
    });
    _threads[consultationId]!['updatedAt'] = DateTime.now().toIso8601String();
    await _persist();
  }

  @override
  Future<void> resolveConsultation(String consultationId) async {
    _checkThread(consultationId);
    _threads[consultationId]!['status'] = 'Resolved';
    await _persist();
  }
}
