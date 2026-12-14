import 'package:flutter_test/flutter_test.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/data/model/subscription_model.dart';

SubscriptionModel sub(int id, String? expiry) => SubscriptionModel.fromJson({
      'id': id,
      'client_id': 1,
      'client': {'name': 'Client $id', 'email': '', 'phone': ''},
      'application_id': 1,
      'application': {'name': 'GestCom'},
      'license_key': 'AAAA-BBBB-CCCC-000$id',
      'max_devices': 2,
      'duration': 12,
      'start_date': expiry == null ? null : '2026-01-01T00:00:00.000000Z',
      'expiry_date': expiry,
      'is_active': 1,
      'type_app': 0,
      'note': null,
      'created_at': '2026-01-0${id}T10:00:00.000000Z',
      'updated_at': '2026-01-01T10:00:00.000000Z',
      'licenses_count': 0,
    });

void main() {
  test('expiry sort puts the soonest expiry first and never-activated last', () {
    final list = [
      sub(1, null),
      sub(2, '2027-06-01T00:00:00.000000Z'),
      sub(3, '2026-12-20T00:00:00.000000Z'),
      sub(4, '2031-01-01T00:00:00.000000Z'),
    ];

    list.sort(SubscriptionController.compareByExpiry);

    expect(list.map((s) => s.id).toList(), [3, 2, 4, 1]);
  });

  test('parses the backend subscription shape', () {
    final s = sub(2, '2027-06-01T00:00:00.000000Z');
    expect(s.isActive, SubscriptionActive.active);
    expect(s.expiryDate, isNotNull);
    expect(s.typeApp, 0);
  });
}
