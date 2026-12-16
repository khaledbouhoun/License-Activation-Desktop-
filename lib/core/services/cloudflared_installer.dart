import 'dart:io';

import 'package:http/http.dart' as http;

/// Downloads cloudflared.exe once and keeps it in the user's local app data,
/// so it can be copied to a client PC (for example by pasting in AnyDesk).
/// Runs a program with an argument list (no shell) and extra environment.
typedef ProcessRunner = Future<ProcessResult> Function(
    String executable, List<String> arguments, Map<String, String> environment);

Future<ProcessResult> _runProcess(String exe, List<String> args, Map<String, String> env) =>
    Process.run(exe, args, environment: env, runInShell: false);

/// Thrown when no download method worked.
class InstallerDownloadException implements Exception {
  const InstallerDownloadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CloudflaredInstaller {
  CloudflaredInstaller({http.Client Function()? client, String? cacheDirectory, ProcessRunner? runProcess, String? systemRoot})
      : _client = client ?? http.Client.new,
        _dir = cacheDirectory ?? _defaultDirectory(),
        _run = runProcess ?? _runProcess,
        _systemRoot = systemRoot ?? Platform.environment['SystemRoot'] ?? r'C:\Windows';

  final http.Client Function() _client;
  final String _dir;
  final ProcessRunner _run;
  final String _systemRoot;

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
    try {
      try {
        await _downloadWithDart(uri, part);
      } on HandshakeException catch (e) {
        // Dart checks certificates with its own TLS library and the roots it
        // can read from Windows. On some PCs (missing root certificate
        // updates, an antivirus or proxy that inspects HTTPS) that fails while
        // Windows itself trusts the site. Download through Windows instead,
        // which still checks the certificate.
        await _downloadWithWindows(uri, part, e);
      } on TlsException catch (e) {
        await _downloadWithWindows(uri, part, e);
      }
      _checkExecutable(part);
      if (File(path).existsSync()) File(path).deleteSync();
      part.renameSync(path);
      return path;
    } finally {
      if (part.existsSync()) part.deleteSync();
    }
  }

  Future<void> _downloadWithDart(Uri uri, File part) async {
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
    } finally {
      client.close();
    }
  }

  /// curl.exe (Windows 10 1803+) and then PowerShell, both using Windows'
  /// own TLS (Schannel) and certificate store. The URL and the target path
  /// are passed as separate arguments or environment variables, never
  /// pasted into a command line.
  static const _powerShellDownload = r'''
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
Invoke-WebRequest -UseBasicParsing -Uri $env:SOFTEL_DOWNLOAD_URL -OutFile $env:SOFTEL_DOWNLOAD_OUT
''';

  Future<void> _downloadWithWindows(Uri uri, File part, Object firstError) async {
    final url = uri.toString();
    final errors = <String>['app: ${firstError.toString().split('\n').first}'];

    final curl = '$_systemRoot\\System32\\curl.exe';
    {
      try {
        final r = await _run(curl, [
          '--location',
          '--fail',
          '--silent',
          '--show-error',
          '--retry',
          '2',
          '--connect-timeout',
          '30',
          '--output',
          part.path,
          url,
        ], const {});
        if (r.exitCode == 0 && part.existsSync()) return;
        errors.add('curl: ${r.stderr.toString().trim()}');
      } on ProcessException catch (e) {
        errors.add('curl: ${e.message}');
      }
    }

    try {
      final ps = '$_systemRoot\\System32\\WindowsPowerShell\\v1.0\\powershell.exe';
      final r = await _run(ps, [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        _powerShellDownload,
      ], {'SOFTEL_DOWNLOAD_URL': url, 'SOFTEL_DOWNLOAD_OUT': part.path});
      if (r.exitCode == 0 && part.existsSync()) return;
      errors.add('PowerShell: ${r.stderr.toString().trim()}');
    } on ProcessException catch (e) {
      errors.add('PowerShell: ${e.message}');
    }

    throw InstallerDownloadException(
      'This PC could not verify the secure connection to the download site. '
      'This usually comes from missing Windows updates (root certificates) or an antivirus that scans HTTPS. '
      'Download cloudflared in the browser instead, or update Windows and try again.'
      ' Details: ${errors.join(' | ')}',
    );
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
