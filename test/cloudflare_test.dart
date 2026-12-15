import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:softel_control/controller/auth_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/functions/cloudflare_validators.dart';
import 'package:softel_control/core/services/admin_session.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/cloudflare/install_card.dart';

const token = 'eyJhIjoiYWNjb3VudCIsInQiOiJ0dW5uZWwiLCJzIjoic2VjcmV0In0';

void main() {
  group('models', () {
    test('tunnel with routes and connections parses', () {
      final t = CloudflareTunnel.fromJson({
        'id': 7,
        'client_id': 3,
        'application_id': null,
        'cf_tunnel_id': 'c1744f8b-faa1-48a4-9e5c-02ac921467fa',
        'name': 'atlas-shop',
        'status': 'healthy',
        'status_checked_at': '2026-12-15T10:00:00.000000Z',
        'created_at': '2026-12-15T09:00:00.000000Z',
        'client': {'id': 3, 'name': 'Atlas'},
        'application': null,
        'routes': [
          {
            'id': 1,
            'cloudflare_tunnel_id': 7,
            'zone_id': 'z1',
            'zone_name': 'example.com',
            'hostname': 'shop.example.com',
            'service_url': 'http://localhost:8080',
            'public_url': 'https://shop.example.com',
          },
          {
            'id': 2,
            'cloudflare_tunnel_id': 7,
            'zone_id': 'z1',
            'zone_name': 'example.com',
            'hostname': 'api.example.com',
            'service_url': 'http://localhost:3000',
          },
        ],
        'connections': [
          {'colo_name': 'MRS', 'origin_ip': '1.2.3.4', 'client_version': '2026.11.0', 'opened_at': '2026-12-15T09:30:00Z'},
        ],
      });
      expect(t.name, 'atlas-shop');
      expect(t.clientName, 'Atlas');
      expect(t.status, TunnelStatus.healthy);
      expect(t.isOnline, isTrue);
      expect(t.routes, hasLength(2));
      expect(t.routes.first.subdomain, 'shop');
      expect(t.routes.first.publicUrl, 'https://shop.example.com');
      expect(t.connections.single.coloName, 'MRS');
      expect(t.applicationName, isNull);
    });

    test('unknown status values are tolerated', () {
      expect(parseTunnelStatus('inactive'), TunnelStatus.inactive);
      expect(parseTunnelStatus('deleted'), TunnelStatus.deleted);
      expect(parseTunnelStatus('something-new'), TunnelStatus.unknown);
      expect(parseTunnelStatus(null), TunnelStatus.unknown);
    });

    test('install command is masked for display', () {
      const info = TunnelInstallInfo(
        downloadUrl: 'https://example.test/cloudflared.exe',
        token: token,
        command: 'cloudflared.exe service install $token',
      );
      expect(info.maskedCommand, isNot(contains(token)));
      expect(info.maskedCommand, startsWith('cloudflared.exe service install eyJhIj'));
    });
  });

  group('validators', () {
    test('tunnel name', () {
      expect(validateTunnelName('atlas-shop_1.main'), isNull);
      expect(validateTunnelName(''), isNotNull);
      expect(validateTunnelName('-start'), isNotNull);
      expect(validateTunnelName('has space'), isNotNull);
      expect(validateTunnelName('a' * 101), isNotNull);
    });

    test('subdomain', () {
      expect(validateSubdomain('shop'), isNull);
      expect(validateSubdomain('my-shop2'), isNull);
      expect(validateSubdomain('a.b'), isNotNull);
      expect(validateSubdomain('-shop'), isNotNull);
      expect(validateSubdomain('shop-'), isNotNull);
      expect(validateSubdomain('a' * 64), isNotNull);
    });

    test('local service url, same rules as the server', () {
      for (final ok in [
        'http://localhost:8080',
        'https://192.168.1.10:8443',
        'http://localhost',
        'http://pos-server.local:80/',
        'http://[::1]:8080',
      ]) {
        expect(validateServiceUrl(ok), isNull, reason: ok);
      }
      for (final bad in [
        'localhost:8080',
        'ftp://localhost:21',
        'http://user:pass@localhost:8080',
        'http://localhost:8080/admin',
        'http://localhost:0',
        'http://localhost:70000',
        'http://localhost:8080?x=1',
      ]) {
        expect(validateServiceUrl(bad), isNotNull, reason: bad);
      }
    });

    test('tunnel name suggestion', () {
      expect(suggestTunnelName('Atlas Shop'), 'atlas-shop');
      expect(suggestTunnelName('  ** '), 'tunnel');
      expect(validateTunnelName(suggestTunnelName('École Nour (Oran)')), isNull);
    });
  });

  group('server errors', () {
    test('validation error shows the first field message', () {
      final r = http.Response(
        jsonEncode({'message': 'invalid', 'errors': {'subdomain': ['shop.example.com is already in use.']}}),
        422,
      );
      expect(apiErrorMessage(r), 'shop.example.com is already in use.');
    });

    test('cloudflare error and unreadable bodies', () {
      expect(apiErrorMessage(http.Response(jsonEncode({'error': 'Cloudflare: boom'}), 502)), 'Cloudflare: boom');
      expect(apiErrorMessage(http.Response('<html>', 503)), contains('not configured'));
      expect(apiErrorMessage(http.Response('', 401)), contains('admin key'));
    });
  });

  group('admin key login', () {
    test('only HTTP 200 from /admin/ping counts as a valid key', () async {
      String? sentKey;
      final client = MockClient((req) async {
        sentKey = req.headers['X-DESKTOP-APP-KEY'];
        expect(req.url.path, endsWith('/api/admin/ping'));
        return http.Response(sentKey == 'right' ? '{"ok":true}' : '{"error":"Unauthorized"}',
            sentKey == 'right' ? 200 : 401);
      });
      expect(await AuthController.checkAdminKey('right', client: client), AdminKeyCheck.valid);
      expect(sentKey, 'right');
      expect(await AuthController.checkAdminKey('wrong', client: client), AdminKeyCheck.invalid);
    });

    test('pasted keys lose spaces and line breaks', () {
      expect(normalizeAdminKey('  abc\r\ndef \t'), 'abcdef');
    });

    test('server errors and network failures are not a wrong key', () async {
      final down = MockClient((_) async => http.Response('oops', 500));
      expect(await AuthController.checkAdminKey('k', client: down), AdminKeyCheck.unreachable);
      final offline = MockClient((_) async => throw http.ClientException('offline'));
      expect(await AuthController.checkAdminKey('k', client: offline), AdminKeyCheck.unreachable);
    });

    test('the session key is sent on admin requests and forgotten on logout', () {
      AdminSession.signIn('  abc  ');
      expect(AdminSession.headers()['X-DESKTOP-APP-KEY'], 'abc');
      AdminSession.signOut();
      expect(AdminSession.isSignedIn, isFalse);
      expect(AdminSession.headers()['X-DESKTOP-APP-KEY'], '');
    });
  });

  group('install card', () {
    Widget wrap(Widget w) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w)));
    const info = TunnelInstallInfo(
      downloadUrl: 'https://example.test/cloudflared.exe',
      token: token,
      command: 'cloudflared.exe service install $token',
    );

    testWidgets('asks to load the command first', (tester) async {
      var loaded = false;
      await tester.pumpWidget(wrap(InstallCard(
        info: null,
        loading: false,
        showToken: false,
        onLoad: () => loaded = true,
        onToggleToken: () {},
      )));
      expect(find.textContaining('Run as administrator'), findsOneWidget);
      await tester.tap(find.byKey(const Key('install-load')));
      expect(loaded, isTrue);
    });

    testWidgets('token is hidden until Show is pressed', (tester) async {
      var shown = false;
      Future<void> build() => tester.pumpWidget(wrap(InstallCard(
            info: info,
            loading: false,
            showToken: shown,
            onLoad: () {},
            onToggleToken: () => shown = !shown,
          )));
      await build();
      SelectableText cmd() => tester.widget<SelectableText>(find.byKey(const Key('install-command')));
      expect(cmd().data, isNot(contains(token)));
      expect(find.text('Show'), findsOneWidget);

      await tester.tap(find.byKey(const Key('install-toggle')));
      await build();
      expect(cmd().data, contains(token));
      expect(find.text('Hide'), findsOneWidget);
    });
  });
}
