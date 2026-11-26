import 'package:flutter_test/flutter_test.dart';
import 'package:jobsite_crew/models/worker.dart';

void main() {
  group('Worker.fromJson', () {
    test('reads a full record', () {
      final w = Worker.fromJson({
        'id': 7,
        'firstName': 'Ana',
        'lastName': 'Reyes',
        'email': 'ana@example.com',
        'phone': '+1 512 555 0101',
        'image': 'https://example.com/ana.png',
        'age': 34,
        'company': {
          'title': 'Rigging Foreman',
          'department': 'Rigging',
          'name': 'ATX Steel',
          'address': {'address': '100 Main St', 'city': 'Austin', 'state': 'Texas'},
        },
      });

      expect(w.fullName, 'Ana Reyes');
      expect(w.initials, 'AR');
      expect(w.role, 'Rigging Foreman');
      expect(w.department, 'Rigging');
      expect(w.siteAddress, '100 Main St, Austin, Texas');
    });

    test('survives missing fields', () {
      final w = Worker.fromJson({'id': 1});

      expect(w.fullName, '');
      expect(w.initials, '?');
      expect(w.role, 'Crew member');
      expect(w.department, 'General');
      expect(w.siteAddress, '');
    });

    test('falls back to home address when company has none', () {
      final w = Worker.fromJson({
        'id': 2,
        'address': {'city': 'Round Rock', 'state': 'Texas'},
      });

      expect(w.siteAddress, 'Round Rock, Texas');
    });
  });

  test('WorkerPage skips bad rows and reads the total', () {
    final page = WorkerPage.fromJson({
      'users': [
        {'id': 1, 'firstName': 'A'},
        'not a user',
        {'id': 2, 'firstName': 'B'},
      ],
      'total': 208,
    });

    expect(page.workers.length, 2);
    expect(page.total, 208);
  });
}
