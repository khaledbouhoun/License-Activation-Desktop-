/// Holds the admin key typed on the login screen, in memory only.
///
/// The key is never written to disk or compiled into the app. The server
/// checks it on every admin request (X-Desktop-App-Key header).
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
