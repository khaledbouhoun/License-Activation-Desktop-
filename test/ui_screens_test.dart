// Renders every screen and dialog with sample data, in light and dark, at
// several window sizes, and fails on any layout error (overflow, exception).
//
// Runs on Windows only, because it loads the real Windows fonts so text is
// measured as in the app. Set UI_SHOTS_DIR to also save a PNG of each screen.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/auth_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/controller/license_controller.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/core/theme/app_theme.dart';
import 'package:softel_control/core/theme/theme_controller.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'package:softel_control/data/model/client_model.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/data/model/license_model.dart';
import 'package:softel_control/data/model/subscription_model.dart';
import 'package:softel_control/main_screen.dart';
import 'package:softel_control/view/auth/login_screen.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/core/services/anydesk/anydesk_service.dart';
import 'package:softel_control/core/services/anydesk/windows_registry.dart';
import 'package:softel_control/view/anydesk/anydesk_config_dialog.dart';
import 'package:softel_control/view/client/add_edit_client_dialog.dart';
import 'package:softel_control/view/cloudflare/create_tunnel_dialog.dart';
import 'package:softel_control/view/cloudflare/route_dialog.dart';
import 'package:softel_control/view/license/license_view.dart';
import 'package:softel_control/view/subscription/add_subscription_dialog.dart';
import 'package:softel_control/view/subscription/edit_subscription_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

// ─── Controllers that never touch the network ───────────────────────────────

class _Clients extends ClientController {
  @override
  Future<void> loadClients() async {}
}

class _Apps extends ApplicationController {
  @override
  Future<void> loadApplications() async {}
}

class _Subs extends SubscriptionController {
  @override
  Future<void> loadSubscriptions() async {}
}

class _Dash extends DashboardController {
  @override
  Future<void> loadLicence() async {}
}

class _Cloudflare extends CloudflareController {
  @override
  Future<void> loadTunnels({bool refreshStatus = true}) async {}
  @override
  Future<void> loadZones({bool force = false}) async {
    zones.assignAll([CloudflareZone.fromJson({'id': 'z1', 'name': 'softel.dz'})]);
  }

  @override
  Future<void> refreshDetails({bool quiet = false}) async {}
}

class _Licences extends LicenseController {
  @override
  Future<void> loadLicenses() async {
    licenses.assignAll([
      for (var i = 0; i < 3; i++)
        LicenseModel.fromJson({
          'id': i + 1,
          'subscription_id': 1,
          'device_id': 'a8f3c2d1e9b7${i}f40',
          'device_model': ['Samsung Galaxy A54', 'Xiaomi Redmi Note 12', 'Oppo A78'][i],
          'last_sync_date': DateTime.now().subtract(Duration(minutes: i * 900)).toUtc().toIso8601String(),
          'start_date': DateTime(2026, 3, 2 + i).toUtc().toIso8601String(),
        }),
    ]);
  }
}

// ─── Sample data ─────────────────────────────────────────────────────────────

final _now = DateTime.now();
String _iso(DateTime d) => d.toUtc().toIso8601String();

final _clients = [
  for (final (i, n) in ['Atlas Distribution', 'Pharmacie Nour', 'École El Amel', 'Boulangerie Ben Ali', 'Sarl Tassili Food'].indexed)
    ClientModel(
      id: i + 1,
      name: n,
      email: '${n.split(' ').first.toLowerCase()}@example.dz',
      phone: '21355512340$i',
      address: ['Oran', 'Alger', 'Tlemcen', 'Blida', 'Sétif'][i],
      createdAt: DateTime(2025, 4 + i, 10),
    ),
];

final _apps = [
  ApplicationModel(id: 1, name: 'Al Moiin Caisse', createdAt: DateTime(2024, 9, 1)),
  ApplicationModel(id: 2, name: 'Softel Stock', createdAt: DateTime(2025, 1, 12)),
  ApplicationModel(id: 3, name: 'Gestion École', createdAt: DateTime(2025, 6, 3)),
];

List<SubscriptionModel> _subscriptions() => [
  for (var i = 0; i < 14; i++)
    SubscriptionModel.fromJson({
      'id': i + 1,
      'client_id': _clients[i % 5].id,
      'client': {'name': _clients[i % 5].name, 'email': _clients[i % 5].email, 'phone': _clients[i % 5].phone},
      'application_id': _apps[i % 3].id,
      'application': {'name': _apps[i % 3].name},
      'license_key': 'SFT-${(4821 + i * 137).toString().padLeft(4, '0')}-K${i}QZ-77${i}A',
      'max_devices': [3, 5, 1, 10][i % 4],
      'duration': 12,
      'start_date': i == 13 ? null : _iso(_now.subtract(Duration(days: 300 - i * 25))),
      'expiry_date': i == 13 ? null : _iso(_now.add(Duration(days: [-12, 9, 25, 120, 240, 2, 64][i % 7]))),
      'is_active': i % 6 == 0 ? 0 : 1,
      'type_app': i % 3,
      'note': i % 3 == 0 ? 'Second PC at the warehouse, renew with the client manager before the end of the month' : null,
      'created_at': _iso(DateTime(_now.year, (_now.month - i % 6).clamp(1, 12), 5)),
      'updated_at': _iso(_now),
      'licenses_count': i % 4,
    }),
];

final _tunnels = [
  for (var i = 0; i < 4; i++)
    CloudflareTunnel.fromJson({
      'id': i + 1,
      'client_id': _clients[i].id,
      'cf_tunnel_id': 'c1744f8b-faa1-48a4-9e5c-02ac921467f$i',
      'name': ['atlas-shop', 'nour-caisse', 'amel-ecole', 'benali-pos'][i],
      'status': ['healthy', 'degraded', 'inactive', 'down'][i],
      'status_checked_at': _iso(_now),
      'created_at': _iso(DateTime(2026, 12, 1 + i)),
      'client': {'id': _clients[i].id, 'name': _clients[i].name},
      'routes': [
        for (var r = 0; r < (i == 2 ? 0 : i + 1); r++)
          {
            'id': r + 1,
            'cloudflare_tunnel_id': i + 1,
            'zone_id': 'z1',
            'zone_name': 'softel.dz',
            'hostname': '${['shop', 'api', 'admin', 'pos'][r]}-${i + 1}.softel.dz',
            'service_url': 'http://localhost:${8080 + r}',
          },
      ],
      'connections': i == 0
          ? [
              {'colo_name': 'MRS', 'origin_ip': '105.98.12.4', 'client_version': '2026.11.0', 'opened_at': _iso(_now)},
              {'colo_name': 'CDG', 'origin_ip': '105.98.12.4', 'client_version': '2026.11.0', 'opened_at': _iso(_now)},
            ]
          : [],
    }),
];

// ─── Fonts ───────────────────────────────────────────────────────────────────

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final file = File(f);
      if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }

  const win = r'C:\Windows\Fonts';
  final segoe = ['$win\\segoeui.ttf', '$win\\seguisb.ttf', '$win\\segoeuib.ttf', '$win\\segoeuil.ttf'];
  for (final f in ['Segoe UI Variable Text', 'Segoe UI Variable Display', 'Segoe UI']) {
    await family(f, segoe);
  }
  await family('Cascadia Mono', ['$win\\CascadiaMono.ttf', '$win\\consola.ttf']);

  final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  await family('MaterialIcons', ['$flutterRoot\\bin\\cache\\artifacts\\material_fonts\\materialicons-regular.otf']);
  final pubCache = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['LOCALAPPDATA']}\\Pub\\Cache';
  final fa = Directory('$pubCache\\hosted\\pub.dev\\font_awesome_flutter-11.0.0\\lib\\fonts');
  if (fa.existsSync()) {
    for (final f in fa.listSync().whereType<File>()) {
      final base = f.uri.pathSegments.last.toLowerCase();
      if (base.contains('brands')) await family('packages/font_awesome_flutter/FontAwesomeBrands', [f.path]);
    }
  }
}

// ─── Harness ─────────────────────────────────────────────────────────────────

final _shotsDir = Platform.environment['UI_SHOTS_DIR'];
final _boundary = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  if (_shotsDir == null) return;
  await tester.runAsync(() async {
    final boundary = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_shotsDir\\$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void _register() {
  Get.reset();
  Get.testMode = true;
  Get.put(ThemeController(), permanent: true);
  Get.put(AuthController(), permanent: true);
  final dash = Get.put<DashboardController>(_Dash(), permanent: true);
  final clients = Get.put<ClientController>(_Clients(), permanent: true);
  final apps = Get.put<ApplicationController>(_Apps(), permanent: true);
  clients.clients.assignAll(_clients);
  apps.applications.assignAll(_apps);
  final subs = Get.put<SubscriptionController>(_Subs(), permanent: true);
  subs.subscriptions.assignAll(_subscriptions());
  subs.applyFilters();
  final cf = Get.put<CloudflareController>(_Cloudflare(), permanent: true);
  cf.tunnels.assignAll(_tunnels);
  dash.licenses.assignAll([
    for (var i = 0; i < 30; i++)
      LicenseModel(id: i, subscriptionId: 1, startDate: _now.subtract(Duration(days: i * 6))),
  ]);
  Get.lazyPut<LicenseController>(() => _Licences(), fenix: true);
  Get.put(
    AnyDeskController(
      service: AnyDeskService(
        registry: _MemRegistry(),
        launcher: (_) async => true,
        fileExists: (p) => p.toLowerCase() == _anyDeskExe.toLowerCase(),
        listDirectory: (_) => const [],
        environment: const {'USERPROFILE': r'C:\Users\Staff'},
        appDirectory: r'C:\Apps\Softel',
      ),
      prefs: null,
    ),
    permanent: true,
  ).executablePath.value = _anyDeskExe;
}

const _anyDeskExe = r'C:\Users\Staff\Downloads\AnyDesk.exe';

class _MemRegistry implements RegistryAccess {
  final _data = <String, String>{};
  @override
  String? readString(RegistryRoot root, String path, {String? name}) =>
      _data['${root == RegistryRoot.classesRoot ? 'Software\\Classes\\' : ''}$path|$name'.toLowerCase()];
  @override
  void writeString(RegistryRoot root, String path, String value, {String? name}) =>
      _data['$path|$name'.toLowerCase()] = value;
  @override
  void deleteTree(RegistryRoot root, String path) {}
}

Widget _app(Widget home, ThemeMode mode) => RepaintBoundary(
  key: _boundary,
  child: GetMaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppThemes.light,
    darkTheme: AppThemes.dark,
    themeMode: mode,
    home: home,
  ),
);

void main() {
  final onWindows = Platform.isWindows && File(r'C:\Windows\Fonts\segoeui.ttf').existsSync();

  setUpAll(() async {
    if (onWindows) await _loadFonts();
  });

  // Plugins the screens call (window buttons, clipboard).
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('window_manager'), (call) async => false);
  });

  const sizes = {'1920x1080': Size(1920, 1050), '1366x768': Size(1366, 730), '1024x640': Size(1024, 640)};

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    for (final entry in sizes.entries) {
      final tag = '${mode.name}-${entry.key}';

      testWidgets('all screens render without layout errors ($tag)', (tester) async {
        if (!onWindows) return markTestSkipped('needs the Windows fonts');
        await tester.binding.setSurfaceSize(entry.value);
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        _register();
        final dash = Get.find<DashboardController>();
        final cf = Get.find<CloudflareController>();

        // Login
        await tester.pumpWidget(_app(const LoginScreen(), mode));
        await _shot(tester, '$tag-01-login');
        Get.find<AuthController>().errorText.value = 'Incorrect password';
        await _shot(tester, '$tag-02-login-error');
        Get.find<AuthController>().errorText.value = '';

        // Shell pages
        await tester.pumpWidget(_app(const MainScreen(), mode));
        await tester.pump();
        await _shot(tester, '$tag-03-dashboard');

        dash.changeNavigation('/subscriptions');
        await _shot(tester, '$tag-04-subscriptions');
        Get.find<SubscriptionController>().toggleSelection(1);
        Get.find<SubscriptionController>().toggleSelection(2);
        await _shot(tester, '$tag-05-subscriptions-selected');
        Get.find<SubscriptionController>().selectAll(false);

        dash.changeNavigation('/clients');
        await _shot(tester, '$tag-06-clients');
        dash.changeNavigation('/applications');
        await _shot(tester, '$tag-07-applications');
        dash.changeNavigation('/tunnels');
        await _shot(tester, '$tag-08-tunnels');
        cf.selected.value = _tunnels.first;
        cf.install.value = const TunnelInstallInfo(
          downloadUrl: 'https://example.test/cloudflared.exe',
          token: 'eyJhIjoiYWNjb3VudCIsInQiOiJ0dW5uZWwiLCJzIjoic2VjcmV0In0',
          command: 'cloudflared.exe service install eyJhIjoiYWNjb3VudCIsInQiOiJ0dW5uZWwiLCJzIjoic2VjcmV0In0',
        );
        await _shot(tester, '$tag-09-tunnel-details');
        cf.selected.value = null;

        // Empty states
        final apps = Get.find<ApplicationController>();
        apps.applications.clear();
        dash.changeNavigation('/applications');
        await _shot(tester, '$tag-10-applications-empty');
        apps.applications.assignAll(_apps);

        // Dialogs
        dash.changeNavigation('/subscriptions');
        await tester.pump(const Duration(milliseconds: 400));
        Get.dialog(const AddEditSubscriptionDialog());
        await _shot(tester, '$tag-11-dialog-new-subscription');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));
        Get.dialog(EditSubscriptionDialog(subscription: _subscriptions()[1], isDuplicate: false));
        await _shot(tester, '$tag-12-dialog-edit-subscription');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));
        Get.dialog(const AddEditClientDialog());
        await _shot(tester, '$tag-13-dialog-client');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));
        Get.dialog(const CreateTunnelDialog(clientId: 1));
        await _shot(tester, '$tag-14-dialog-tunnel');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));
        cf.selected.value = _tunnels.first;
        Get.dialog(const RouteDialog());
        await _shot(tester, '$tag-15-dialog-route');
        Get.back();
        cf.selected.value = null;
        await tester.pump(const Duration(milliseconds: 400));

        // Remote support (AnyDesk)
        final ad = Get.find<AnyDeskController>();
        dash.changeNavigation('/remote');
        await _shot(tester, '$tag-18-remote-support');
        ad.idController.text = '987 654 321';
        await tester.runAsync(() => ad.connect());
        await _shot(tester, '$tag-19-remote-waiting');
        ad.reset();
        showAnyDeskConfigDialog();
        await tester.pump(const Duration(milliseconds: 400));
        ad.testIntegration();
        await _shot(tester, '$tag-20-dialog-anydesk');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));
        dash.changeNavigation('/subscriptions');
        showConfirmDialog(
          title: 'Delete this subscription?',
          message: 'The licence key stops working on every device. This cannot be undone.',
          confirmLabel: 'Delete subscription',
          onConfirm: () {},
        );
        await _shot(tester, '$tag-16-dialog-confirm');
        Get.back();
        await tester.pump(const Duration(milliseconds: 400));

        // Licences page (separate route)
        Get.to(() => const LicensesView(), arguments: {'subscription': _subscriptions()[1]});
        await _shot(tester, '$tag-17-licences');
        Get.back(result: 3);
        await tester.pump(const Duration(milliseconds: 600));

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 6));
      });
    }
  }
}
