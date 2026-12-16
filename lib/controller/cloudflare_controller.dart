import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:softel_control/core/functions/auth_post.dart';
import 'package:softel_control/core/services/cloudflared_installer.dart';
import 'package:softel_control/core/services/windows_clipboard.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/linkapi.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Reads the error the server returned: {"error": "..."} for Cloudflare
/// failures, {"message": "...", "errors": {...}} for validation (422).
String apiErrorMessage(http.Response response) {
  try {
    final body = jsonDecode(response.body);
    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        return first is List && first.isNotEmpty ? first.first.toString() : first.toString();
      }
      if (body['error'] != null) return body['error'].toString();
      if (body['message'] != null) return body['message'].toString();
    }
  } catch (_) {}
  return switch (response.statusCode) {
    401 => 'The admin key was refused. Log in again.',
    503 => 'Cloudflare is not configured on the server.',
    _ => 'Request failed (${response.statusCode})',
  };
}

class CloudflareController extends GetxController {
  final RxList<CloudflareTunnel> tunnels = <CloudflareTunnel>[].obs;
  final RxList<CloudflareZone> zones = <CloudflareZone>[].obs;
  final RxBool isLoading = false.obs;
  final RxnInt clientFilter = RxnInt();

  // Details panel
  final Rxn<CloudflareTunnel> selected = Rxn<CloudflareTunnel>();
  final RxBool detailsLoading = false.obs;
  final RxString detailsError = ''.obs;
  final Rxn<TunnelInstallInfo> install = Rxn<TunnelInstallInfo>();
  final RxBool installLoading = false.obs;
  final RxBool showToken = false.obs;

  /// Copying cloudflared.exe to the clipboard (downloads it the first time).
  final RxBool installerBusy = false.obs;
  CloudflaredInstaller installer = CloudflaredInstaller();
  void Function(List<String> paths) copyFilesToClipboard = WindowsClipboard.copyFiles;
  Future<bool> Function(Uri url) openDownloadInBrowser = launchUrl;
  Timer? _statusTimer;

  static const statusRefreshEvery = Duration(seconds: 10);

  List<CloudflareTunnel> get visibleTunnels => clientFilter.value == null
      ? tunnels
      : tunnels.where((t) => t.clientId == clientFilter.value).toList();

  @override
  void onClose() {
    _statusTimer?.cancel();
    super.onClose();
  }

  Future<void> loadTunnels({bool refreshStatus = true}) async {
    isLoading.value = true;
    try {
      final response = await authGet('${AppLink.cloudflareTunnels}?refresh=${refreshStatus ? 1 : 0}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        tunnels.value = data.map((e) => CloudflareTunnel.fromJson(Map<String, dynamic>.from(e))).toList();
      } else {
        AppNotify.snackbar('Tunnels', apiErrorMessage(response));
      }
    } catch (e) {
      AppNotify.snackbar('Tunnels', 'Cannot load tunnels: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadZones({bool force = false}) async {
    if (zones.isNotEmpty && !force) return;
    try {
      final response = await authGet(AppLink.cloudflareZones);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        zones.value = data.map((e) => CloudflareZone.fromJson(Map<String, dynamic>.from(e))).toList();
      } else {
        AppNotify.snackbar('Domains', apiErrorMessage(response));
      }
    } catch (e) {
      AppNotify.snackbar('Domains', 'Cannot load domains: $e');
    }
  }

  /// Returns null on success, or the error to show in the dialog.
  Future<String?> createTunnel({required int clientId, int? applicationId, required String name}) async {
    try {
      final response = await authPost(AppLink.cloudflareTunnels, {
        'client_id': clientId,
        'application_id': ?applicationId,
        'name': name.trim(),
      });
      if (response.statusCode == 201) {
        final tunnel = CloudflareTunnel.fromJson(jsonDecode(response.body));
        tunnels.insert(0, tunnel);
        openDetails(tunnel);
        return null;
      }
      return apiErrorMessage(response);
    } catch (e) {
      return 'Cannot reach the server: $e';
    }
  }

  void openDetails(CloudflareTunnel tunnel) {
    selected.value = tunnel;
    install.value = null;
    showToken.value = false;
    detailsError.value = '';
    refreshDetails();
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(statusRefreshEvery, (_) => refreshDetails(quiet: true));
  }

  void closeDetails() {
    _statusTimer?.cancel();
    _statusTimer = null;
    selected.value = null;
    install.value = null; // forget the token
    showToken.value = false;
    loadTunnels(refreshStatus: false);
  }

  Future<void> refreshDetails({bool quiet = false}) async {
    final current = selected.value;
    if (current == null) return;
    if (!quiet) detailsLoading.value = true;
    try {
      final response = await authGet('${AppLink.cloudflareTunnels}/${current.id}');
      if (selected.value?.id != current.id) return; // closed meanwhile
      if (response.statusCode == 200) {
        selected.value = CloudflareTunnel.fromJson(jsonDecode(response.body));
        detailsError.value = '';
      } else {
        detailsError.value = apiErrorMessage(response);
      }
    } catch (e) {
      detailsError.value = 'Cannot reach the server';
    } finally {
      detailsLoading.value = false;
    }
  }

  Future<void> loadInstall() async {
    final current = selected.value;
    if (current == null) return;
    installLoading.value = true;
    try {
      final response = await authGet('${AppLink.cloudflareTunnels}/${current.id}/install');
      if (response.statusCode == 200) {
        install.value = TunnelInstallInfo.fromJson(jsonDecode(response.body));
      } else {
        AppNotify.snackbar('Install', apiErrorMessage(response));
      }
    } catch (e) {
      AppNotify.snackbar('Install', 'Cannot reach the server: $e');
    } finally {
      installLoading.value = false;
    }
  }

  /// Puts cloudflared.exe on the clipboard as a file, ready to paste on the
  /// client PC (in Explorer or an AnyDesk window). Returns true on success.
  Future<bool> copyInstallerToClipboard() async {
    if (installerBusy.value) return false;
    installerBusy.value = true;
    try {
      if (install.value == null) await loadInstall();
      final url = install.value?.downloadUrl ?? '';
      if (url.isEmpty) {
        AppNotify.show('Installer', 'The server did not give a download link for cloudflared.', tone: Tone.danger);
        return false;
      }
      final path = await installer.ensure(url);
      copyFilesToClipboard([path]);
      AppNotify.show(
        'cloudflared.exe copied',
        'Paste it with Ctrl+V in a folder on the client PC, for example C:\\cloudflared.',
        tone: Tone.success,
      );
      return true;
    } on InstallerDownloadException catch (e) {
      // Let the browser download it: it uses Windows' own certificate checks.
      final url = install.value?.downloadUrl;
      if (url != null && url.isNotEmpty) await openDownloadInBrowser(Uri.parse(url));
      AppNotify.show(
        'Download opened in the browser',
        '${e.message.split(' Details:').first} The browser is downloading it now: copy cloudflared.exe from Downloads.',
        tone: Tone.warning,
        duration: const Duration(seconds: 12),
      );
      return false;
    } catch (e) {
      AppNotify.show('Installer', 'Could not copy cloudflared.exe: ${_reason(e)}', tone: Tone.danger);
      return false;
    } finally {
      installerBusy.value = false;
    }
  }

  static String _reason(Object e) => switch (e) {
        FormatException(:final message) => message,
        StateError(:final message) => message,
        _ => e.toString(),
      };

  Future<bool> deleteTunnel(CloudflareTunnel tunnel) async {
    try {
      final response = await authDelete('${AppLink.cloudflareTunnels}/${tunnel.id}', {});
      if (response.statusCode == 200) {
        tunnels.removeWhere((t) => t.id == tunnel.id);
        if (selected.value?.id == tunnel.id) closeDetails();
        AppNotify.snackbar('Tunnel deleted', '${tunnel.name} was removed from Cloudflare');
        return true;
      }
      AppNotify.snackbar('Delete failed', apiErrorMessage(response));
    } catch (e) {
      AppNotify.snackbar('Delete failed', 'Cannot reach the server: $e');
    }
    return false;
  }

  /// Adds a route ([route] null) or edits one. Returns null or the error.
  Future<String?> saveRoute({
    TunnelRoute? route,
    required String subdomain,
    required String zoneId,
    required String serviceUrl,
  }) async {
    final tunnel = selected.value;
    if (tunnel == null) return 'No tunnel selected';
    final body = {'subdomain': subdomain.trim(), 'zone_id': zoneId, 'service_url': serviceUrl.trim()};
    try {
      final base = '${AppLink.cloudflareTunnels}/${tunnel.id}/routes';
      final response = route == null ? await authPost(base, body) : await authPut('$base/${route.id}', body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        await refreshDetails(quiet: true);
        return null;
      }
      return apiErrorMessage(response);
    } catch (e) {
      return 'Cannot reach the server: $e';
    }
  }

  Future<void> deleteRoute(TunnelRoute route) async {
    final tunnel = selected.value;
    if (tunnel == null) return;
    try {
      final response = await authDelete('${AppLink.cloudflareTunnels}/${tunnel.id}/routes/${route.id}', {});
      if (response.statusCode == 200) {
        await refreshDetails(quiet: true);
      } else {
        AppNotify.snackbar('Delete failed', apiErrorMessage(response));
      }
    } catch (e) {
      AppNotify.snackbar('Delete failed', 'Cannot reach the server: $e');
    }
  }
}
