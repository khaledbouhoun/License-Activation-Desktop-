// Client-side checks that mirror the server rules for tunnels and routes.
// The server validates again; these only give faster feedback.

final _tunnelName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');
final _subdomain = RegExp(r'^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$');
final _serviceUrl = RegExp(
  r'^https?://(localhost|(\d{1,3}\.){3}\d{1,3}|\[[0-9a-fA-F:]+\]|([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)(\.[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*)(:(?<port>\d{1,5}))?/?$',
);

String? validateTunnelName(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter a tunnel name';
  if (v.length > 100) return 'At most 100 characters';
  if (!_tunnelName.hasMatch(v)) return 'Letters, digits, dot, dash and underscore only';
  return null;
}

String? validateSubdomain(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter a subdomain';
  if (!_subdomain.hasMatch(v)) return 'Letters, digits and dashes only (max 63), no dots';
  return null;
}

String? validateServiceUrl(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter the local service, e.g. http://localhost:8080';
  if (v.length > 255) return 'Too long';
  final m = _serviceUrl.firstMatch(v);
  if (m == null) return 'Must look like http://localhost:8080 (no path)';
  final port = m.namedGroup('port');
  if (port != null) {
    final p = int.parse(port);
    if (p < 1 || p > 65535) return 'The port must be between 1 and 65535';
  }
  return null;
}

// A suggested tunnel name from a client name: "Atlas Shop" -> "atlas-shop".
String suggestTunnelName(String clientName) {
  final s = clientName
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return s.isEmpty ? 'tunnel' : (s.length > 60 ? s.substring(0, 60) : s);
}
