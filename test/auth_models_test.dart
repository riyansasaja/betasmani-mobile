import 'package:flutter_test/flutter_test.dart';
import 'package:my_slicing_app/features/auth/data/auth_models.dart';

void main() {
  test('parses PIN login response and mobile approval', () {
    final session = AuthSession.fromJson({
      'access_token': 'token-123',
      'requires_pin_change': false,
      'user': {'id': 7, 'nip': '19800101', 'name': 'Pegawai'},
      'device': {'status': 'active', 'mobile_access_granted': true},
    });

    expect(session.accessToken, 'token-123');
    expect(session.requiresPinChange, isFalse);
    expect(session.device?.mobileAccessGranted, isTrue);
    expect(session.user.nip, '19800101');
  });

  test('parses first-login PIN change requirement and pending device', () {
    final session = AuthSession.fromJson({
      'access_token': 'token-456',
      'requires_pin_change': true,
      'device': {'status': 'pending', 'mobile_access_granted': false},
    });

    expect(session.requiresPinChange, isTrue);
    expect(session.device?.status, 'pending');
    expect(session.device?.mobileAccessGranted, isFalse);
  });
}
