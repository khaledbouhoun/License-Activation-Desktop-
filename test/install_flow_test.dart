import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/services/cloudflared_installer.dart';
import 'package:softel_control/core/services/windows_clipboard.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/cloudflare/install_card.dart';

Uint8List fakeExe([int size = CloudflaredInstaller.minSize + 10]) => Uint8List(size)
  ..[0] = 0x4D
  ..[1] = 0x5A;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('softel-installer-'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('cloudflared download', () {
    test('downloads once, then reuses the cached file', () async {
      var requests = 0;
      final installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: () => MockClient((_) async {
          requests++;
          return http.Response.bytes(fakeExe(), 200);
        }),
      );
      final path = await installer.ensure('https://example.test/cloudflared-windows-amd64.exe');
      expect(path, endsWith(r'\cloudflared.exe'));
      expect(File(path).lengthSync(), CloudflaredInstaller.minSize + 10);
      await installer.ensure('https://example.test/cloudflared-windows-amd64.exe');
      expect(requests, 1);
    });

    test('refuses non-https links, HTTP errors and files that are not programs', () async {
      CloudflaredInstaller make(http.Response r) =>
          CloudflaredInstaller(cacheDirectory: dir.path, client: () => MockClient((_) async => r));
      expect(make(http.Response('', 200)).ensure('http://example.test/x.exe'), throwsFormatException);
      await expectLater(make(http.Response('', 404)).ensure('https://example.test/x.exe'), throwsA(isA<HttpException>()));
      await expectLater(
        make(http.Response.bytes(Uint8List(CloudflaredInstaller.minSize + 1), 200)).ensure('https://example.test/x.exe'),
        throwsFormatException,
      );
      await expectLater(make(http.Response.bytes(fakeExe(100), 200)).ensure('https://example.test/x.exe'), throwsFormatException);
      expect(File('${dir.path}\\cloudflared.exe').existsSync(), isFalse);
      expect(File('${dir.path}\\cloudflared.exe.part').existsSync(), isFalse);
    });
  });

  group('certificate error fallback', () {
    http.Client tlsFails() => MockClient((_) async => throw const HandshakeException('CERTIFICATE_VERIFY_FAILED'));

    test('downloads through curl.exe when Dart cannot verify the certificate', () async {
      final calls = <(String, List<String>, Map<String, String>)>[];
      final installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: tlsFails,
        systemRoot: r'C:\Win',
        runProcess: (exe, args, env) async {
          calls.add((exe, args, env));
          File(args[args.indexOf('--output') + 1]).writeAsBytesSync(fakeExe());
          return ProcessResult(1, 0, '', '');
        },
      );
      final path = await installer.ensure('https://example.test/cloudflared.exe?a=1&b=2');
      expect(File(path).existsSync(), isTrue);
      expect(calls.single.$1, r'C:\Win\System32\curl.exe');
      expect(calls.single.$2.last, 'https://example.test/cloudflared.exe?a=1&b=2'); // its own argument
      expect(calls.single.$2, isNot(contains('--insecure')));
      expect(calls.single.$2, isNot(contains('-k')));
    });

    test('then PowerShell, with the link passed in the environment', () async {
      final calls = <(String, List<String>, Map<String, String>)>[];
      final installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: tlsFails,
        systemRoot: r'C:\Win',
        runProcess: (exe, args, env) async {
          calls.add((exe, args, env));
          if (exe.endsWith('curl.exe')) return ProcessResult(1, 35, '', 'schannel: failed');
          File(env['SOFTEL_DOWNLOAD_OUT']!).writeAsBytesSync(fakeExe());
          return ProcessResult(2, 0, '', '');
        },
      );
      await installer.ensure('https://example.test/x.exe');
      expect(calls, hasLength(2));
      expect(calls.last.$1, endsWith(r'powershell.exe'));
      expect(calls.last.$3['SOFTEL_DOWNLOAD_URL'], 'https://example.test/x.exe');
      expect(calls.last.$2.join(' '), isNot(contains('example.test')));
    });

    test('a clear error when every method fails, and nothing is kept', () async {
      final installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: tlsFails,
        systemRoot: r'C:\Win',
        runProcess: (exe, args, env) async => ProcessResult(1, 1, '', 'failed'),
      );
      await expectLater(
        installer.ensure('https://example.test/x.exe'),
        throwsA(isA<InstallerDownloadException>().having((e) => e.message, 'message', contains('browser'))),
      );
      expect(dir.listSync(), isEmpty);
    });

    test('other errors (HTTP 404) do not trigger the fallback', () async {
      var ran = false;
      final installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: () => MockClient((_) async => http.Response('', 404)),
        runProcess: (exe, args, env) async {
          ran = true;
          return ProcessResult(1, 0, '', '');
        },
      );
      await expectLater(installer.ensure('https://example.test/x.exe'), throwsA(isA<HttpException>()));
      expect(ran, isFalse);
    });

    test('real curl.exe download (set DOWNLOAD_TEST=1)', () async {
      final installer = CloudflaredInstaller(cacheDirectory: dir.path, client: tlsFails);
      final path = await installer.ensure(
          'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe');
      expect(File(path).lengthSync(), greaterThan(10 * 1024 * 1024));
    }, skip: Platform.environment['DOWNLOAD_TEST'] != '1', timeout: const Timeout(Duration(minutes: 5)));
  });

  test('controller opens the browser when no download method works', () async {
    Get.testMode = true;
    final c = CloudflareController();
    c.install.value = const TunnelInstallInfo(downloadUrl: 'https://example.test/x.exe', token: 't', command: 'c');
    c.installer = CloudflaredInstaller(
      cacheDirectory: dir.path,
      client: () => MockClient((_) async => throw const HandshakeException('CERTIFICATE_VERIFY_FAILED')),
      runProcess: (exe, args, env) async => ProcessResult(1, 1, '', 'failed'),
    );
    Uri? opened;
    c.openDownloadInBrowser = (u) async {
      opened = u;
      return true;
    };
    c.copyFilesToClipboard = (_) => fail('nothing to copy');
    expect(await c.copyInstallerToClipboard(), isFalse);
    expect(opened.toString(), 'https://example.test/x.exe');
    Get.reset();
  });

  group('copy installer to the clipboard', () {
    setUp(() {
      Get.testMode = true;
    });
    tearDown(Get.reset);

    test('downloads and puts the file on the clipboard', () async {
      final c = CloudflareController();
      c.install.value = const TunnelInstallInfo(
        downloadUrl: 'https://example.test/cloudflared.exe',
        token: 't',
        command: 'cloudflared.exe service install t',
      );
      c.installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: () => MockClient((_) async => http.Response.bytes(fakeExe(), 200)),
      );
      List<String>? copied;
      c.copyFilesToClipboard = (paths) => copied = paths;
      expect(await c.copyInstallerToClipboard(), isTrue);
      expect(copied!.single, endsWith(r'\cloudflared.exe'));
      expect(c.installerBusy.value, isFalse);
    });

    test('a failed download copies nothing', () async {
      final c = CloudflareController();
      c.install.value = const TunnelInstallInfo(downloadUrl: 'https://example.test/x.exe', token: 't', command: 'c');
      c.installer = CloudflaredInstaller(
        cacheDirectory: dir.path,
        client: () => MockClient((_) async => http.Response('', 500)),
      );
      var copied = false;
      c.copyFilesToClipboard = (_) => copied = true;
      expect(await c.copyInstallerToClipboard(), isFalse);
      expect(copied, isFalse);
    });

    test('real Windows clipboard holds the file (set CLIPBOARD_TEST=1; replaces your clipboard)', () async {
      final f = File('${dir.path}\\cloudflared.exe')..writeAsBytesSync(fakeExe(10));
      WindowsClipboard.copyFiles([f.path]);
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-STA',
        '-Command',
        r'Add-Type -AssemblyName System.Windows.Forms; [Windows.Forms.Clipboard]::GetFileDropList() -join "|"',
      ]);
      expect(r.stdout.toString().trim().toLowerCase(), f.path.toLowerCase());
    }, skip: !Platform.isWindows || Platform.environment['CLIPBOARD_TEST'] != '1');
  });

  group('client AnyDesk ID', () {
    test('saved per client and kept after a restart; invalid IDs are refused', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final a = AnyDeskController(prefs: prefs);
      expect(a.saveClientAnyDeskId(7, '123 456 789'), isNull);
      expect(a.saveClientAnyDeskId(8, 'abc'), isNotNull);
      final restarted = AnyDeskController(prefs: prefs);
      expect(restarted.clientAnyDeskId(7), '123456789');
      expect(restarted.clientAnyDeskId(8), '');
      restarted.saveClientAnyDeskId(7, '');
      expect(restarted.clientAnyDeskId(7), '');
    });
  });

  group('install card steps', () {
    testWidgets('shows copy exe, AnyDesk and command in order', (tester) async {
      var copied = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InstallCard(
              info: null,
              loading: false,
              showToken: false,
              onLoad: () {},
              onToggleToken: () {},
              onCopyInstaller: () => copied = true,
              anyDesk: const Text('anydesk-slot'),
            ),
          ),
        ),
      ));
      final exe = tester.getTopLeft(find.byKey(const Key('install-copy-exe'))).dy;
      final ad = tester.getTopLeft(find.text('anydesk-slot')).dy;
      final cmd = tester.getTopLeft(find.byKey(const Key('install-load'))).dy;
      expect(exe < ad && ad < cmd, isTrue);
      await tester.tap(find.byKey(const Key('install-copy-exe')));
      expect(copied, isTrue);
    });
  });
}
