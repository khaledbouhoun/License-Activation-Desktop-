import 'dart:io';

import 'package:softel_control/core/services/anydesk/windows_registry.dart';

/// Normalizes and checks an AnyDesk ID. AnyDesk shows IDs as digits in
/// groups ("123 456 789"); spaces and dashes are removed.
class AnyDeskId {
  AnyDeskId._();

  static const minDigits = 8;
  static const maxDigits = 12;

  static String normalize(String input) => input.replaceAll(RegExp(r'[\s-]'), '');

  /// Null when [input] is a valid ID, otherwise a message for the user.
  static String? validate(String input) {
    final id = normalize(input);
    if (id.isEmpty) return 'Enter the AnyDesk ID';
    if (!RegExp(r'^\d+$').hasMatch(id)) return 'An AnyDesk ID has digits only';
    if (id.length < minDigits || id.length > maxDigits) return 'An AnyDesk ID has 9 or 10 digits';
    return null;
  }
}

/// Where the anydesk:// protocol is registered.
enum RegistrationScope { none, currentUser, machine }

/// Current state of the anydesk:// protocol on this PC.
class ProtocolRegistration {
  const ProtocolRegistration({required this.scope, this.command, this.executablePath, this.executableExists = false});

  static const none = ProtocolRegistration(scope: RegistrationScope.none);

  final RegistrationScope scope;

  /// The raw shell\open\command value.
  final String? command;

  /// The program the command starts, when it could be read.
  final String? executablePath;
  final bool executableExists;

  bool get isRegistered => scope != RegistrationScope.none;

  /// Registered and pointing to a program that is still there.
  bool get isUsable => isRegistered && executableExists;
}

enum RegisterStatus {
  registered,

  /// Already registered for this user with the same program.
  alreadyRegistered,

  /// Registered for this user with another program that still exists.
  /// Call again with replace: true to change it.
  conflict,
  invalidExecutable,
  registryError,

  /// Written, but reading it back did not give the expected values.
  verificationFailed,
}

class RegisterResult {
  const RegisterResult(this.status, {this.existingPath, this.error});
  final RegisterStatus status;
  final String? existingPath;
  final String? error;
  bool get ok => status == RegisterStatus.registered || status == RegisterStatus.alreadyRegistered;
}

enum ConnectStatus { launched, invalidId, notFound, registrationFailed, launchFailed }

class ConnectResult {
  const ConnectResult(this.status, {this.message, this.executablePath, this.configured = false});
  final ConnectStatus status;
  final String? message;

  /// The AnyDesk program the protocol points to.
  final String? executablePath;

  /// True when this call had to register the protocol first.
  final bool configured;
}

/// Opens a URI with the Windows shell. Returns false when it could not.
typedef UriLauncher = Future<bool> Function(Uri uri);

/// Finds AnyDesk.exe, registers the anydesk:// protocol for the current
/// Windows user (HKCU, no administrator rights) and opens connections.
class AnyDeskService {
  AnyDeskService({
    required this.registry,
    required this.launcher,
    bool Function(String path)? fileExists,
    List<String> Function(String directory)? listDirectory,
    Map<String, String>? environment,
    String? appDirectory,
  })  : _fileExists = fileExists ?? ((p) => File(p).existsSync()),
        _listDirectory = listDirectory ?? _defaultList,
        _env = environment ?? Platform.environment,
        _appDirectory = appDirectory ?? File(Platform.resolvedExecutable).parent.path;

  final RegistryAccess registry;
  final UriLauncher launcher;
  final bool Function(String path) _fileExists;
  final List<String> Function(String directory) _listDirectory;
  final Map<String, String> _env;
  final String _appDirectory;

  static const protocol = 'anydesk';
  static const classesPath = r'Software\Classes\anydesk';
  static const commandPath = r'Software\Classes\anydesk\shell\open\command';

  /// Default location on the main admin PC; one candidate among others.
  static const defaultExecutablePath = r'C:\Users\HP\Downloads\AnyDesk.exe';

  static List<String> _defaultList(String directory) {
    try {
      return Directory(directory).listSync(followLinks: false).whereType<File>().map((f) => f.path).toList();
    } on FileSystemException {
      return const [];
    }
  }

  // ---------------------------------------------------------------------------
  // Executable
  // ---------------------------------------------------------------------------

  /// Null when [path] can be registered, otherwise the reason.
  String? validateExecutable(String path) {
    final p = path.trim();
    if (p.isEmpty) return 'Choose AnyDesk.exe';
    if (!_isAbsoluteWindowsPath(p)) return 'Use the full path, for example C:\\Tools\\AnyDesk.exe';
    if (p.contains('"') || p.contains(RegExp(r'[\x00-\x1F]'))) return 'The path contains characters Windows does not allow';
    final name = _basename(p).toLowerCase();
    if (!name.endsWith('.exe')) return 'Choose the AnyDesk program (.exe)';
    if (!name.startsWith('anydesk')) return 'The file name must start with AnyDesk, like AnyDesk.exe';
    if (!_fileExists(p)) return 'AnyDesk.exe was not found at this path';
    return null;
  }

  /// Places searched for AnyDesk.exe, in order.
  List<String> candidateDirectories({String? customPath}) {
    final home = _env['USERPROFILE'];
    return _unique([
      if (customPath != null && customPath.trim().isNotEmpty) _dirname(customPath.trim()),
      _appDirectory,
      if (home != null) '$home\\Downloads',
      if (home != null) '$home\\Desktop',
      if (_env['OneDrive'] != null) '${_env['OneDrive']}\\Desktop',
      if (_env['ProgramFiles'] != null) '${_env['ProgramFiles']}\\AnyDesk',
      if (_env['ProgramFiles(x86)'] != null) '${_env['ProgramFiles(x86)']}\\AnyDesk',
      _dirname(defaultExecutablePath),
    ]);
  }

  /// All AnyDesk executables found, best match first: the custom path, then
  /// AnyDesk.exe in each folder, then other AnyDesk*.exe copies (such as
  /// "AnyDesk (1).exe" in Downloads).
  List<String> findExecutables({String? customPath}) {
    final found = <String>[];
    if (customPath != null && validateExecutable(customPath) == null) found.add(customPath.trim());
    final dirs = candidateDirectories(customPath: customPath);
    for (final dir in dirs) {
      final exact = '$dir\\AnyDesk.exe';
      if (_fileExists(exact)) found.add(exact);
    }
    for (final dir in dirs) {
      final copies = _listDirectory(dir)
          .where((p) => RegExp(r'^anydesk.*\.exe$', caseSensitive: false).hasMatch(_basename(p)))
          .toList()
        ..sort();
      found.addAll(copies);
    }
    return _unique(found);
  }

  String? findExecutable({String? customPath}) {
    final all = findExecutables(customPath: customPath);
    return all.isEmpty ? null : all.first;
  }

  // ---------------------------------------------------------------------------
  // Protocol registration
  // ---------------------------------------------------------------------------

  /// Reads the registration for this user first, then the machine-wide one.
  ProtocolRegistration readRegistration() {
    String? userCommand;
    String? anyCommand;
    try {
      userCommand = registry.readString(RegistryRoot.currentUser, commandPath);
    } on RegistryException {
      userCommand = null;
    }
    try {
      anyCommand = userCommand ?? registry.readString(RegistryRoot.classesRoot, r'anydesk\shell\open\command');
    } on RegistryException {
      anyCommand = null;
    }
    if (anyCommand == null || anyCommand.trim().isEmpty) return ProtocolRegistration.none;
    final exe = executableFromCommand(anyCommand);
    return ProtocolRegistration(
      scope: userCommand != null ? RegistrationScope.currentUser : RegistrationScope.machine,
      command: anyCommand,
      executablePath: exe,
      executableExists: exe != null && _fileExists(exe),
    );
  }

  /// The program path at the start of a shell\open\command value.
  static String? executableFromCommand(String command) {
    final c = command.trim();
    if (c.isEmpty) return null;
    if (c.startsWith('"')) {
      final end = c.indexOf('"', 1);
      return end > 1 ? c.substring(1, end) : null;
    }
    final m = RegExp(r'^(.+?\.exe)(\s|$)', caseSensitive: false).firstMatch(c);
    return m?.group(1) ?? c.split(' ').first;
  }

  static String commandFor(String exePath) => '"$exePath" "%1"';

  /// Registers anydesk:// for the current user to start [exePath].
  ///
  /// An existing per-user registration that points to another AnyDesk that
  /// still exists is kept unless [replace] is true.
  RegisterResult register(String exePath, {bool replace = false}) {
    final path = exePath.trim();
    final invalid = validateExecutable(path);
    if (invalid != null) return RegisterResult(RegisterStatus.invalidExecutable, error: invalid);

    String? current;
    try {
      current = registry.readString(RegistryRoot.currentUser, commandPath);
    } on RegistryException catch (e) {
      return RegisterResult(RegisterStatus.registryError, error: e.toString());
    }
    if (current != null) {
      final existing = executableFromCommand(current);
      if (existing != null && _samePath(existing, path) && _isComplete()) {
        return RegisterResult(RegisterStatus.alreadyRegistered, existingPath: existing);
      }
      if (existing != null && !_samePath(existing, path) && _fileExists(existing) && !replace) {
        return RegisterResult(RegisterStatus.conflict, existingPath: existing);
      }
    }

    try {
      registry.writeString(RegistryRoot.currentUser, classesPath, 'URL:AnyDesk Protocol');
      registry.writeString(RegistryRoot.currentUser, classesPath, '', name: 'URL Protocol');
      registry.writeString(RegistryRoot.currentUser, commandPath, commandFor(path));
    } on RegistryException catch (e) {
      return RegisterResult(RegisterStatus.registryError, error: e.toString());
    } on ArgumentError catch (e) {
      return RegisterResult(RegisterStatus.registryError, error: e.toString());
    }

    if (!verifyRegistration(path)) return const RegisterResult(RegisterStatus.verificationFailed);
    return RegisterResult(RegisterStatus.registered, existingPath: current == null ? null : executableFromCommand(current));
  }

  /// Reads the per-user keys back and checks they start [exePath].
  bool verifyRegistration(String exePath) {
    try {
      final command = registry.readString(RegistryRoot.currentUser, commandPath);
      if (command == null) return false;
      final exe = executableFromCommand(command);
      return exe != null && _samePath(exe, exePath) && _isComplete();
    } on RegistryException {
      return false;
    }
  }

  bool _isComplete() {
    try {
      return registry.readString(RegistryRoot.currentUser, classesPath, name: 'URL Protocol') != null;
    } on RegistryException {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Connect
  // ---------------------------------------------------------------------------

  /// Makes sure anydesk:// works, then opens `anydesk://<id>`.
  ///
  /// [onConfiguring] is called before the protocol is registered, so the UI
  /// can say so. A launched result only means AnyDesk was opened: the remote
  /// side still has to accept the session.
  Future<ConnectResult> connect(String rawId, {String? customPath, void Function()? onConfiguring}) async {
    final invalid = AnyDeskId.validate(rawId);
    if (invalid != null) return ConnectResult(ConnectStatus.invalidId, message: invalid);
    final id = AnyDeskId.normalize(rawId);

    var registration = readRegistration();
    var configured = false;
    if (!registration.isUsable) {
      onConfiguring?.call();
      final exe = findExecutable(customPath: customPath);
      if (exe == null) {
        return const ConnectResult(
          ConnectStatus.notFound,
          message: 'AnyDesk.exe was not found. Choose it in Configure AnyDesk.',
        );
      }
      // A stale registration (its program is gone) may be replaced.
      final result = register(exe, replace: true);
      if (!result.ok) {
        return ConnectResult(
          ConnectStatus.registrationFailed,
          executablePath: exe,
          message: registerMessage(result),
        );
      }
      configured = true;
      registration = readRegistration();
      if (!registration.isUsable) {
        return ConnectResult(
          ConnectStatus.registrationFailed,
          executablePath: exe,
          message: 'The anydesk:// link was saved but Windows does not report it. Try Register protocol in Configure AnyDesk.',
        );
      }
    }

    bool opened;
    try {
      opened = await launcher(Uri.parse('$protocol://$id'));
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      return ConnectResult(
        ConnectStatus.launchFailed,
        executablePath: registration.executablePath,
        configured: configured,
        message: 'Windows could not open AnyDesk. Check the program in Configure AnyDesk and try again.',
      );
    }
    return ConnectResult(
      ConnectStatus.launched,
      executablePath: registration.executablePath,
      configured: configured,
    );
  }

  static String registerMessage(RegisterResult r) => switch (r.status) {
        RegisterStatus.registered => 'The anydesk:// link is registered for this Windows user.',
        RegisterStatus.alreadyRegistered => 'The anydesk:// link already opens this AnyDesk.',
        RegisterStatus.conflict => 'The anydesk:// link opens another AnyDesk: ${r.existingPath}',
        RegisterStatus.invalidExecutable => r.error ?? 'Choose a valid AnyDesk.exe.',
        RegisterStatus.registryError => 'Windows refused to save the anydesk:// link. ${r.error ?? ''}'.trim(),
        RegisterStatus.verificationFailed => 'The anydesk:// link was saved but reading it back failed.',
      };

  // ---------------------------------------------------------------------------
  // Paths
  // ---------------------------------------------------------------------------

  static bool _isAbsoluteWindowsPath(String p) => RegExp(r'^[A-Za-z]:\\').hasMatch(p) || p.startsWith(r'\\');
  static String _basename(String p) => p.split(RegExp(r'[\\/]')).last;
  static String _dirname(String p) {
    final i = p.lastIndexOf(RegExp(r'[\\/]'));
    return i <= 0 ? p : p.substring(0, i);
  }

  static String _norm(String p) => p.trim().replaceAll('/', '\\').toLowerCase();
  static bool _samePath(String a, String b) => _norm(a) == _norm(b);

  static List<String> _unique(Iterable<String> paths) {
    final seen = <String>{};
    return [for (final p in paths) if (seen.add(_norm(p))) p];
  }
}
