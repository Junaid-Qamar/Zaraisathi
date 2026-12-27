import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/core/models.dart';
import 'package:zarai_saathi/data/demo_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DemoBackend backend;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    backend = DemoBackend(prefs);
  });

  test('farmer can create, update and delete a farm', () async {
    await backend.login('farmer@demo.local', 'Demo1234!');
    final before =
        (await backend.records('farmer', RecordKind.farms).first).items;
    await backend.saveRecord('farmer', RecordKind.farms, {
      'name': 'Test plot',
      'area': 2.0,
    });
    final rows =
        (await backend.records('farmer', RecordKind.farms).first).items;
    expect(rows.length, before.length + 1);
    final added = rows.firstWhere((e) => e.text('name') == 'Test plot');
    await backend.saveRecord('farmer', RecordKind.farms, {
      'area': 4.0,
    }, id: added.id);
    expect(
      (await backend.records('farmer', RecordKind.farms).first).items
          .firstWhere((e) => e.id == added.id)
          .number('area'),
      4,
    );
    await backend.deleteRecord('farmer', RecordKind.farms, added.id);
    expect(
      (await backend.records('farmer', RecordKind.farms).first).items.length,
      before.length,
    );
  });
  test('dashboard queries support multiple independent listeners', () async {
    await backend.login('farmer@demo.local', 'Demo1234!');
    final stream = backend.records('farmer', RecordKind.water);
    final snapshots = await Future.wait([stream.first, stream.first]);
    expect(snapshots.first.items, isNotEmpty);
    expect(
      snapshots.last.items.map((entry) => entry.id).toList(),
      snapshots.first.items.map((entry) => entry.id).toList(),
    );
    await backend.saveRecord('farmer', RecordKind.water, {
      'method': 'Drip',
      'litres': 50,
    });
    final latest = await stream.first;
    expect(latest.items.any((entry) => entry.number('litres') == 50), isTrue);
  });
  test('a new backend restores local records', () async {
    await backend.login('farmer@demo.local', 'Demo1234!');
    await backend.saveRecord('farmer', RecordKind.activities, {
      'title': 'Persistent field test',
    });
    final restored = DemoBackend(prefs);
    expect(
      (await restored.records('farmer', RecordKind.activities).first).items.any(
        (e) => e.text('title') == 'Persistent field test',
      ),
      isTrue,
    );
  });
  test('advisor cannot read farm records; assigned facilitator can', () async {
    await backend.login('advisor@demo.local', 'Demo1234!');
    expect(() => backend.records('farmer', RecordKind.farms), throwsStateError);
    await backend.logout();
    await backend.login('facilitator@demo.local', 'Demo1234!');
    expect(
      (await backend.records('farmer', RecordKind.farms).first).items,
      isNotEmpty,
    );
  });
  test('admin approves requested staff role', () async {
    await backend.login('admin@demo.local', 'Demo1234!');
    final users = (await backend.users().first).items;
    final pending = users.firstWhere((p) => p.requestStatus == 'pending');
    await backend.setRole(pending, Role.advisor, 'approved');
    expect((await backend.profile(pending.id).first)?.role, Role.advisor);
  });
  test('farmer creates consultation and advisor responds', () async {
    await backend.login('farmer@demo.local', 'Demo1234!');
    final farmer = (await backend.profile('farmer').first)!;
    await backend.createConsultation(
      farmer,
      'advisor',
      'Dr. Ayesha Khan',
      'Test question',
      'Hello',
    );
    final thread = (await backend.consultations(farmer).first).items.firstWhere(
      (e) => e.text('subject') == 'Test question',
    );
    await backend.logout();
    await backend.login('advisor@demo.local', 'Demo1234!');
    final advisor = (await backend.profile('advisor').first)!;
    await backend.sendMessage(advisor, thread.id, 'Response');
    expect(
      (await backend.messages(thread.id).first).items.last.text('text'),
      'Response',
    );
    await backend.resolveConsultation(thread.id);
    expect(
      (await backend.consultations(advisor).first).items
          .firstWhere((e) => e.id == thread.id)
          .text('status'),
      'Resolved',
    );
  });
}
