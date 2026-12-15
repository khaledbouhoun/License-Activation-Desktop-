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
