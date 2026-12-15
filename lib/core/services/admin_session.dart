/// Holds the admin key for the signed-in session.
///
/// The key comes from the build config (AppConfig.adminKey) and is set after
/// the login password is accepted. The server checks it on every admin
/// request (X-Desktop-App-Key header).
class AdminSession {
  AdminSession._();

  static String _key = '';

  static String get key => _key;
  static bool get isSignedIn => _key.isNotEmpty;

  static void signIn(String key) => _key = key.replaceAll(RegExp(r'\s'), '');
  static void signOut() => _key = '';

  static Map<String, String> headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-DESKTOP-APP-KEY': _key,
      };
}
