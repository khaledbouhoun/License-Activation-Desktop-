import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/core/services/anydesk/anydesk_service.dart';
import 'package:softel_control/core/services/anydesk/windows_registry.dart';

/// In-memory registry. HKCR is the merge of HKCU\Software\Classes and
/// [machineClasses], like on Windows.
class FakeRegistry implements RegistryAccess {
  final Map<String, Map<String?, String>> user = {};
  final Map<String, Map<String?, String>> machineClasses = {};
  bool failWrites = false;
  bool dropWrites = false;
  int writes = 0;

  static String _k(String p) => p.toLowerCase();

  @override
  String? readString(RegistryRoot root, String path, {String? name}) {
    if (root == RegistryRoot.currentUser) return user[_k(path)]?[name];
    return user[_k('Software\\Classes\\$path')]?[name] ?? machineClasses[_k(path)]?[name];
  }

  @override
  void writeString(RegistryRoot root, String path, String value, {String? name}) {
    if (failWrites) throw RegistryException('write', 5);
    writes++;
    if (dropWrites) return;
    user.putIfAbsent(_k(path), () => {})[name] = value;
  }

  @override
  void deleteTree(RegistryRoot root, String path) =>
      user.removeWhere((k, _) => k == _k(path) || k.startsWith('${_k(path)}\\'));

  void registerUser(String exe) {
    user[_k(AnyDeskService.classesPath)] = {null: 'URL:AnyDesk Protocol', 'URL Protocol': ''};
    user[_k(AnyDeskService.commandPath)] = {null: AnyDeskService.commandFor(exe)};
  }
}

const downloads = r'C:\Users\Test\Downloads';
const downloadsExe = '$downloads\\AnyDesk.exe';
const desktopExe = r'C:\Users\Test\Desktop\AnyDesk.exe';
const programFilesExe = r'C:\Program Files (x86)\AnyDesk\AnyDesk.exe';

class Harness {
  Harness({Set<String>? files, this.launchResult = true}) : files = files ?? {} {
    service = AnyDeskService(
      registry: registry,
      launcher: (uri) async {
        launched.add(uri);
        if (launchThrows) throw Exception('ShellExecute failed');
        return launchResult;
      },
      fileExists: (p) => this.files.contains(p.toLowerCase()),
      listDirectory: (dir) => [
        for (final f in this.files)
          if (f.startsWith('${dir.toLowerCase()}\\') && !f.substring(dir.length + 1).contains('\\')) f,
      ],
      environment: const {
        'USERPROFILE': r'C:\Users\Test',
        'ProgramFiles': r'C:\Program Files',
        'ProgramFiles(x86)': r'C:\Program Files (x86)',
      },
      appDirectory: r'C:\Apps\Softel',
    );
  }

  final Set<String> files;
  final registry = FakeRegistry();
  final launched = <Uri>[];
  bool launchResult;
  bool launchThrows = false;
  late final AnyDeskService service;

  void addFile(String p) => files.add(p.toLowerCase());
  void removeFile(String p) => files.remove(p.toLowerCase());
}

void main() {
  group('AnyDesk ID', () {
    test('accepts grouped digits and normalizes them', () {
      expect(AnyDeskId.validate('123 456 789'), isNull);
      expect(AnyDeskId.validate('1234567890'), isNull);
      expect(AnyDeskId.normalize(' 123-456 789 '), '123456789');
    });

    test('scenario 5: rejects empty and invalid IDs', () {
      expect(AnyDeskId.validate(''), isNotNull);
      expect(AnyDeskId.validate('   '), isNotNull);
      expect(AnyDeskId.validate('12345'), isNotNull);
      expect(AnyDeskId.validate('12345678901234'), isNotNull);
      expect(AnyDeskId.validate('abc123456'), isNotNull);
      expect(AnyDeskId.validate('123456789"&calc'), isNotNull);
    });

    test('scenario 5: connect with a bad ID touches nothing', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      final r = await h.service.connect('12ab');
      expect(r.status, ConnectStatus.invalidId);
      expect(h.registry.writes, 0);
      expect(h.launched, isEmpty);
    });
  });

  group('connect', () {
    test('scenario 1: registered and present opens anydesk://ID directly', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      h.registry.registerUser(downloadsExe);
      final r = await h.service.connect('123 456 789');
      expect(r.status, ConnectStatus.launched);
      expect(r.configured, isFalse);
      expect(h.registry.writes, 0);
      expect(h.launched.single.toString(), 'anydesk://123456789');
    });

    test('scenario 1b: a machine-wide registration is used as is', () async {
      final h = Harness(files: {programFilesExe.toLowerCase()});
      h.registry.machineClasses[r'anydesk\shell\open\command'] = {null: '"$programFilesExe" --url "%1"'};
      final reg = h.service.readRegistration();
      expect(reg.scope, RegistrationScope.machine);
      expect(reg.executablePath, programFilesExe);
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.launched);
      expect(h.registry.writes, 0);
    });

    test('scenario 2: present but not registered configures, verifies, then opens', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      var configuring = false;
      final r = await h.service.connect('123456789', onConfiguring: () => configuring = true);
      expect(configuring, isTrue);
      expect(r.status, ConnectStatus.launched);
      expect(r.configured, isTrue);
      expect(r.executablePath, downloadsExe);
      expect(h.registry.readString(RegistryRoot.currentUser, AnyDeskService.classesPath), 'URL:AnyDesk Protocol');
      expect(h.registry.readString(RegistryRoot.currentUser, AnyDeskService.classesPath, name: 'URL Protocol'), '');
      expect(h.registry.readString(RegistryRoot.currentUser, AnyDeskService.commandPath), '"$downloadsExe" "%1"');
      expect(h.launched, hasLength(1));
    });

    test('scenario 3: missing AnyDesk gives a clear error and writes nothing', () async {
      final h = Harness();
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.notFound);
      expect(r.message, contains('Configure AnyDesk'));
      expect(h.registry.writes, 0);
      expect(h.launched, isEmpty);
    });

    test('scenario 4: registered program moved, the new copy is found and registered', () async {
      final h = Harness(files: {desktopExe.toLowerCase()});
      h.registry.registerUser(downloadsExe); // old place, file no longer there
      expect(h.service.readRegistration().isUsable, isFalse);
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.launched);
      expect(r.configured, isTrue);
      expect(h.service.readRegistration().executablePath, desktopExe);
    });

    test('scenario 6: registry write refused', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      h.registry.failWrites = true;
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.registrationFailed);
      expect(r.message, contains('refused'));
      expect(h.launched, isEmpty);
    });

    test('scenario 6b: write accepted but not readable back', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      h.registry.dropWrites = true;
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.registrationFailed);
      expect(h.launched, isEmpty);
    });

    test('scenario 7: Windows cannot open AnyDesk', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()}, launchResult: false);
      h.registry.registerUser(downloadsExe);
      final r = await h.service.connect('123456789');
      expect(r.status, ConnectStatus.launchFailed);

      h.launchResult = true;
      h.launchThrows = true;
      expect((await h.service.connect('123456789')).status, ConnectStatus.launchFailed);
    });
  });

  group('detection', () {
    test('searches custom path, app folder, Downloads, Desktop and Program Files', () {
      final h = Harness();
      final dirs = h.service.candidateDirectories(customPath: r'D:\Tools\AnyDesk.exe').map((d) => d.toLowerCase());
      expect(dirs, containsAll([
        r'd:\tools',
        r'c:\apps\softel',
        downloads.toLowerCase(),
        r'c:\users\test\desktop',
        r'c:\program files\anydesk',
        r'c:\program files (x86)\anydesk',
        r'c:\users\hp\downloads',
      ]));
    });

    test('prefers the custom path, finds renamed downloads like "AnyDesk (1).exe"', () {
      final h = Harness(files: {r'c:\users\test\downloads\anydesk (1).exe', r'd:\tools\anydesk.exe'});
      expect(h.service.findExecutable(customPath: r'D:\Tools\AnyDesk.exe'), r'D:\Tools\AnyDesk.exe');
      expect(h.service.findExecutable()!.toLowerCase(), r'c:\users\test\downloads\anydesk (1).exe');
    });

    test('rejects paths that are not an existing AnyDesk program', () {
      final h = Harness(files: {r'c:\tools\notepad.exe', downloadsExe.toLowerCase()});
      expect(h.service.validateExecutable(''), isNotNull);
      expect(h.service.validateExecutable(r'AnyDesk.exe'), isNotNull);
      expect(h.service.validateExecutable(r'C:\Tools\notepad.exe'), isNotNull);
      expect(h.service.validateExecutable(r'C:\Tools\AnyDesk.exe'), isNotNull); // missing
      expect(h.service.validateExecutable('C:\\Tools\\Any"Desk.exe'), isNotNull);
      expect(h.service.validateExecutable(downloadsExe), isNull);
    });
  });

  group('register', () {
    test('does not replace another existing AnyDesk without asking', () {
      final h = Harness(files: {downloadsExe.toLowerCase(), desktopExe.toLowerCase()});
      h.registry.registerUser(downloadsExe);
      final r = h.service.register(desktopExe);
      expect(r.status, RegisterStatus.conflict);
      expect(r.existingPath, downloadsExe);
      expect(h.registry.writes, 0);

      final replaced = h.service.register(desktopExe, replace: true);
      expect(replaced.status, RegisterStatus.registered);
      expect(h.service.readRegistration().executablePath, desktopExe);
    });

    test('same program is reported as already registered', () {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      h.registry.registerUser(downloadsExe);
      expect(h.service.register(downloadsExe.toUpperCase().replaceAll('ANYDESK.EXE', 'AnyDesk.exe')).status,
          RegisterStatus.alreadyRegistered);
      expect(h.registry.writes, 0);
    });

    test('reads the program from quoted and unquoted commands', () {
      expect(AnyDeskService.executableFromCommand(r'"C:\A b\AnyDesk.exe" "%1"'), r'C:\A b\AnyDesk.exe');
      expect(AnyDeskService.executableFromCommand(r'C:\Tools\AnyDesk.exe %1'), r'C:\Tools\AnyDesk.exe');
      expect(AnyDeskService.executableFromCommand(''), isNull);
    });
  });

  group('controller', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('scenario 8 and 9: a chosen path is saved and comes back after a restart', () async {
      final h = Harness(files: {desktopExe.toLowerCase()});
      final prefs = await SharedPreferences.getInstance();
      final first = AnyDeskController(service: h.service, prefs: prefs, picker: (_) async => desktopExe)..onInit();
      await first.browse();
      expect(first.executablePath.value, desktopExe);
      expect(first.register()!.ok, isTrue);

      final restarted = AnyDeskController(service: h.service, prefs: prefs)..onInit();
      expect(restarted.executablePath.value, desktopExe);
      expect(restarted.registration.value.executablePath, desktopExe);
    });

    test('scenario 8: an invalid manual path is refused and not saved', () async {
      final h = Harness();
      final prefs = await SharedPreferences.getInstance();
      final c = AnyDeskController(service: h.service, prefs: prefs)..onInit();
      expect(c.setExecutablePath(r'C:\nope\AnyDesk.exe'), isFalse);
      expect(c.configOk.value, isFalse);
      expect(prefs.getString(AnyDeskController.pathKey), isNull);
    });

    test('states: invalid ID stays Ready, success ends Waiting for authorization, never "connected"', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      final prefs = await SharedPreferences.getInstance();
      final c = AnyDeskController(service: h.service, prefs: prefs)..onInit();

      c.idController.text = '12';
      await c.connect();
      expect(c.state.value, AnyDeskState.ready);
      expect(c.idError.value, isNotNull);

      c.idController.text = '123 456 789';
      await c.connect();
      expect(c.state.value, AnyDeskState.waitingForAuthorization);
      expect(c.message.value, contains('accepts'));
      expect(c.recentIds, ['123456789']);
      expect(prefs.getString(AnyDeskController.pathKey), downloadsExe); // saved after auto-setup
    });

    test('states: missing AnyDesk ends in Error with a reason', () async {
      final h = Harness();
      final prefs = await SharedPreferences.getInstance();
      final c = AnyDeskController(service: h.service, prefs: prefs)..onInit();
      await c.connect('123456789');
      expect(c.state.value, AnyDeskState.error);
      expect(c.message.value, contains('not found'));
    });

    test('test integration lists each check', () async {
      final h = Harness(files: {downloadsExe.toLowerCase()});
      final prefs = await SharedPreferences.getInstance();
      final c = AnyDeskController(service: h.service, prefs: prefs)..onInit();
      c.detect();
      expect(c.testIntegration().every((x) => x.ok), isFalse); // not registered yet
      c.register();
      expect(c.testIntegration().every((x) => x.ok), isTrue);
    });
  });

  group('Windows registry (real, temporary key)', () {
    final skip = !Platform.isWindows;
    const temp = r'Software\Classes\softel-control-test-protocol';

    test('writes, reads back and deletes a per-user key', () {
      final reg = Win32Registry();
      try {
        expect(reg.readString(RegistryRoot.currentUser, temp), isNull);
        reg.writeString(RegistryRoot.currentUser, temp, 'URL:Test Protocol');
        reg.writeString(RegistryRoot.currentUser, temp, '', name: 'URL Protocol');
        reg.writeString(RegistryRoot.currentUser, '$temp\\shell\\open\\command', r'"C:\Dossier é\AnyDesk.exe" "%1"');
        expect(reg.readString(RegistryRoot.currentUser, temp), 'URL:Test Protocol');
        expect(reg.readString(RegistryRoot.currentUser, temp, name: 'URL Protocol'), '');
        expect(reg.readString(RegistryRoot.currentUser, '$temp\\shell\\open\\command'), r'"C:\Dossier é\AnyDesk.exe" "%1"');
        expect(reg.readString(RegistryRoot.classesRoot, r'softel-control-test-protocol\shell\open\command'),
            r'"C:\Dossier é\AnyDesk.exe" "%1"');
      } finally {
        reg.deleteTree(RegistryRoot.currentUser, temp);
      }
      expect(reg.readString(RegistryRoot.currentUser, temp), isNull);
    }, skip: skip);

    test('refuses to write outside HKEY_CURRENT_USER', () {
      expect(() => Win32Registry().writeString(RegistryRoot.classesRoot, 'x', 'y'), throwsArgumentError);
    }, skip: skip);
  });
}
