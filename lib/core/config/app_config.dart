import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Values compiled into the app at build time with
/// `--dart-define-from-file=config/local.json` (that file is git-ignored).
///
/// The admin key ends up inside the .exe, so the build must stay internal.
class AppConfig {
  AppConfig._();

  /// The backend's DESKTOP_APP_KEY, sent on every admin request.
  static const String adminKey = String.fromEnvironment('ADMIN_KEY');

  /// SHA-256 of `softel-control:<password>` for the shared login password.
  /// Defaults to the hash of the standard password; override it with
  /// LOGIN_PASSWORD_HASH to use another password without changing the code.
  static const String loginPasswordHash = String.fromEnvironment(
    'LOGIN_PASSWORD_HASH',
    defaultValue: '7e7b0c55c419f1af05fd0887b650ffa0d2178265b08db5d6e01b88d8b2b37936',
  );

  static bool get hasAdminKey => adminKey.trim().isNotEmpty;

  /// Hash used for [loginPasswordHash].
  static String hashPassword(String password) =>
      sha256.convert(utf8.encode('softel-control:$password')).toString();

  /// Whether [password] is the shared login password.
  static bool checkPassword(String password, {String? expectedHash}) {
    final expected = (expectedHash ?? loginPasswordHash).toLowerCase();
    final actual = hashPassword(password);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
}
