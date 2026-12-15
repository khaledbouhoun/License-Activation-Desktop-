import 'dart:io';

import 'package:http/http.dart' as http;

/// Downloads cloudflared.exe once and keeps it in the user's local app data,
/// so it can be copied to a client PC (for example by pasting in AnyDesk).
class CloudflaredInstaller {
  CloudflaredInstaller({http.Client Function()? client, String? cacheDirectory})
      : _client = client ?? http.Client.new,
        _dir = cacheDirectory ?? _defaultDirectory();

  final http.Client Function() _client;
  final String _dir;

  /// Smaller files are not a real cloudflared build (it is tens of MB).
  static const minSize = 1024 * 1024;

  static String _defaultDirectory() {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return '$base\\Softel Control\\cloudflared';
  }

  /// The file is named as the install command expects it.
  String get path => '$_dir\\cloudflared.exe';

  bool get isCached {
    final f = File(path);
    return f.existsSync() && f.lengthSync() >= minSize;
  }

  /// Returns the path of cloudflared.exe, downloading it from [url] when it
  /// is not cached yet (or [refresh] is true).
  Future<String> ensure(String url, {bool refresh = false}) async {
    if (!refresh && isCached) return path;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') throw const FormatException('The download link is not a valid https link');

    Directory(_dir).createSync(recursive: true);
    final part = File('$path.part');
    final client = _client();
    try {
      final response = await client.send(http.Request('GET', uri)).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException('Download failed (HTTP ${response.statusCode})', uri: uri);
      }
      final sink = part.openWrite();
      try {
        await response.stream.pipe(sink).timeout(const Duration(minutes: 5));
      } finally {
        await sink.close();
      }
      _checkExecutable(part);
      if (File(path).existsSync()) File(path).deleteSync();
      part.renameSync(path);
      return path;
    } finally {
      client.close();
      if (part.existsSync()) part.deleteSync();
    }
  }

  static void _checkExecutable(File f) {
    final length = f.lengthSync();
    final head = f.openSync()..setPositionSync(0);
    final magic = head.readSync(2);
    head.closeSync();
    if (length < minSize || magic.length < 2 || magic[0] != 0x4D || magic[1] != 0x5A) {
      throw const FormatException('The downloaded file is not a Windows program');
    }
  }
}
