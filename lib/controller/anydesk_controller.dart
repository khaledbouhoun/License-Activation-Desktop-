import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:softel_control/core/services/anydesk/anydesk_service.dart';
import 'package:softel_control/core/services/anydesk/windows_registry.dart';
import 'package:softel_control/core/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// What the AnyDesk panel shows. Opening AnyDesk is not a connection: the
/// remote user still has to accept it, so the last state is "waiting".
enum AnyDeskState { ready, configuring, opening, waitingForAuthorization, error }

/// Picks a file; returns its path or null when cancelled.
typedef ExecutablePicker = Future<String?> Function(String? initialDirectory);

Future<String?> _pickExecutable(String? initialDirectory) async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(label: 'AnyDesk program', extensions: ['exe']),
    ],
    initialDirectory: initialDirectory,
    confirmButtonText: 'Use this file',
  );
  return file?.path;
}

class AnyDeskController extends GetxController {
  AnyDeskController({AnyDeskService? service, SharedPreferences? prefs, ExecutablePicker? picker})
      : _injected = service,
        _prefsOverride = prefs,
        _picker = picker ?? _pickExecutable;

  static const pathKey = 'anydesk_exe_path';
  static const recentKey = 'anydesk_recent_ids';
  static const maxRecent = 6;

  final AnyDeskService? _injected;
  AnyDeskService? _service;
  final SharedPreferences? _prefsOverride;
  final ExecutablePicker _picker;

  AnyDeskService get service => _service ??= _injected ?? AnyDeskService(
        registry: Win32Registry(),
        launcher: (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
      );

  SharedPreferences? get _prefs =>
      _prefsOverride ?? (Get.isRegistered<MyServices>() ? Get.find<MyServices>().sharedPreferences : null);

  final idController = TextEditingController();

  final state = AnyDeskState.ready.obs;
  final message = ''.obs;
  final idError = RxnString();

  /// The ID of the last AnyDesk window opened, for the status line.
  final lastId = ''.obs;
  final recentIds = <String>[].obs;

  /// Path chosen by the user (saved), shown in the configure dialog.
  final executablePath = ''.obs;
  final registration = ProtocolRegistration.none.obs;

  /// Busy flag for the configure dialog buttons.
  final configBusy = false.obs;

  /// Result line in the configure dialog, with its tone.
  final configMessage = ''.obs;
  final configOk = true.obs;

  /// Results of the last Test integration.
  final checks = <IntegrationCheck>[].obs;

  bool get busy => state.value == AnyDeskState.configuring || state.value == AnyDeskState.opening;

  @override
  void onInit() {
    super.onInit();
    executablePath.value = _prefs?.getString(pathKey) ?? '';
    recentIds.assignAll(_prefs?.getStringList(recentKey) ?? const []);
    refreshRegistration();
  }

  @override
  void onClose() {
    idController.dispose();
    super.onClose();
  }

  void refreshRegistration() {
    if (!Platform.isWindows && _injected == null) return;
    try {
      registration.value = service.readRegistration();
    } catch (_) {
      registration.value = ProtocolRegistration.none;
    }
  }

  /// The path the next connect or registration uses.
  String? get preferredPath => executablePath.value.trim().isEmpty ? null : executablePath.value.trim();

  // ---------------------------------------------------------------------------
  // Connect
  // ---------------------------------------------------------------------------

  Future<void> connect([String? id]) async {
    if (busy) return;
    if (id != null) idController.text = id;
    final raw = idController.text;
    final invalid = AnyDeskId.validate(raw);
    idError.value = invalid;
    if (invalid != null) return;

    final normalized = AnyDeskId.normalize(raw);
    state.value = AnyDeskState.opening;
    message.value = 'Opening AnyDesk for ${groupAnyDeskId(normalized)}…';

    final result = await service.connect(
      raw,
      customPath: preferredPath,
      onConfiguring: () {
        state.value = AnyDeskState.configuring;
        message.value = 'Setting up the anydesk:// link for this Windows user…';
      },
    );
    refreshRegistration();

    switch (result.status) {
      case ConnectStatus.launched:
        if (result.configured && result.executablePath != null) _savePath(result.executablePath!);
        lastId.value = normalized;
        _remember(normalized);
        state.value = AnyDeskState.waitingForAuthorization;
        message.value = 'AnyDesk is open. The session starts when the person at ${groupAnyDeskId(normalized)} accepts it.';
      case ConnectStatus.invalidId:
        idError.value = result.message;
        state.value = AnyDeskState.ready;
        message.value = '';
      case ConnectStatus.notFound:
      case ConnectStatus.registrationFailed:
      case ConnectStatus.launchFailed:
        state.value = AnyDeskState.error;
        message.value = result.message ?? 'AnyDesk could not be opened.';
    }
  }

  // ---------------------------------------------------------------------------
  // AnyDesk ID saved per client (this PC only)
  // ---------------------------------------------------------------------------

  static String clientKey(int clientId) => 'anydesk_client_$clientId';

  String clientAnyDeskId(int clientId) => _prefs?.getString(clientKey(clientId)) ?? '';

  /// Saves a valid ID for the client; an empty value forgets it.
  /// Returns the validation message when the ID is not valid.
  String? saveClientAnyDeskId(int clientId, String raw) {
    if (raw.trim().isEmpty) {
      _prefs?.remove(clientKey(clientId));
      return null;
    }
    final invalid = AnyDeskId.validate(raw);
    if (invalid != null) return invalid;
    _prefs?.setString(clientKey(clientId), AnyDeskId.normalize(raw));
    return null;
  }

  /// Back to Ready, e.g. after the session was accepted or the user gave up.
  void reset() {
    state.value = AnyDeskState.ready;
    message.value = '';
  }

  void clearIdError() {
    if (idError.value != null) idError.value = null;
  }

  void _remember(String id) {
    final list = [id, ...recentIds.where((e) => e != id)].take(maxRecent).toList();
    recentIds.assignAll(list);
    _prefs?.setStringList(recentKey, list);
  }

  void forgetRecent(String id) {
    recentIds.remove(id);
    _prefs?.setStringList(recentKey, recentIds.toList());
  }

  // ---------------------------------------------------------------------------
  // Configure dialog
  // ---------------------------------------------------------------------------

  void _savePath(String path) {
    executablePath.value = path;
    _prefs?.setString(pathKey, path);
  }

  void _config(String text, {bool ok = true}) {
    configMessage.value = text;
    configOk.value = ok;
  }

  /// Saves a path typed or picked by the user, after checking it.
  bool setExecutablePath(String path) {
    final p = path.trim();
    final invalid = service.validateExecutable(p);
    if (invalid != null) {
      _config(invalid, ok: false);
      return false;
    }
    _savePath(p);
    _config('AnyDesk path saved.');
    return true;
  }

  Future<void> browse() async {
    final current = preferredPath;
    final initialDir = current != null && current.contains('\\') ? current.substring(0, current.lastIndexOf('\\')) : null;
    final picked = await _picker(initialDir);
    if (picked == null) return;
    setExecutablePath(picked);
  }

  void detect() {
    final found = service.findExecutables(customPath: preferredPath);
    if (found.isEmpty) {
      _config('AnyDesk.exe was not found in Downloads, Desktop, Program Files or the app folder. Use Browse to choose it.',
          ok: false);
      return;
    }
    _savePath(found.first);
    _config(found.length == 1 ? 'Found AnyDesk at ${found.first}' : 'Found ${found.length} copies. Using ${found.first}');
  }

  /// Registers the protocol with the saved path. Returns the result so the
  /// dialog can ask before replacing another AnyDesk.
  RegisterResult? register({bool replace = false}) {
    final path = preferredPath ?? service.findExecutable();
    if (path == null) {
      _config('Choose AnyDesk.exe first (Browse or Detect).', ok: false);
      return null;
    }
    configBusy.value = true;
    try {
      final result = service.register(path, replace: replace);
      if (result.ok) _savePath(path);
      if (result.status != RegisterStatus.conflict) _config(AnyDeskService.registerMessage(result), ok: result.ok);
      return result;
    } finally {
      configBusy.value = false;
      refreshRegistration();
    }
  }

  /// Checks every part without opening AnyDesk.
  List<IntegrationCheck> testIntegration() {
    refreshRegistration();
    final reg = registration.value;
    final path = preferredPath;
    final pathProblem = path == null ? 'No path saved' : service.validateExecutable(path);
    final list = [
      IntegrationCheck('AnyDesk program', pathProblem == null, pathProblem ?? path!),
      IntegrationCheck(
        'anydesk:// link registered',
        reg.isRegistered,
        switch (reg.scope) {
          RegistrationScope.currentUser => 'For this Windows user',
          RegistrationScope.machine => 'For all users (AnyDesk installer)',
          RegistrationScope.none => 'Not registered. Connect or Register protocol will set it up.',
        },
      ),
      if (reg.isRegistered)
        IntegrationCheck(
          'Link opens an existing program',
          reg.executableExists,
          reg.executablePath ?? 'Unknown program',
        ),
    ];
    checks.assignAll(list);
    final ok = list.every((c) => c.ok);
    _config(ok ? 'Everything is ready. Connect will open AnyDesk directly.' : 'Some checks failed. See the list above.', ok: ok);
    return list;
  }
}

/// "123456789" → "123 456 789", the way AnyDesk shows IDs.
String groupAnyDeskId(String id) {
  final b = StringBuffer();
  for (var i = 0; i < id.length; i++) {
    if (i > 0 && (id.length - i) % 3 == 0) b.write(' ');
    b.write(id[i]);
  }
  return b.toString();
}

class IntegrationCheck {
  const IntegrationCheck(this.label, this.ok, this.detail);
  final String label;
  final bool ok;
  final String detail;
}
