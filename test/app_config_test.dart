import 'package:flutter_test/flutter_test.dart';
import 'package:softel_control/core/config/app_config.dart';

void main() {
  group('login password', () {
    test('accepts the standard password', () {
      expect(AppConfig.checkPassword('softel@2026'), isTrue);
    });

    test('rejects other passwords', () {
      expect(AppConfig.checkPassword(''), isFalse);
      expect(AppConfig.checkPassword('Softel@2026'), isFalse);
      expect(AppConfig.checkPassword('softel@2026 '), isFalse);
    });

    test('a custom hash replaces the default', () {
      final hash = AppConfig.hashPassword('other-pass');
      expect(AppConfig.checkPassword('other-pass', expectedHash: hash), isTrue);
      expect(AppConfig.checkPassword('softel@2026', expectedHash: hash), isFalse);
    });
  });
}
