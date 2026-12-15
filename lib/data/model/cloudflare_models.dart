// Data returned by /api/cloudflare/*. Cloudflare credentials and tunnel
// tokens never live in these models, except [TunnelInstallInfo], which is
// only kept in memory while the install card is open.

DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

class CloudflareZone {
  final String id;
  final String name;

  const CloudflareZone({required this.id, required this.name});

  factory CloudflareZone.fromJson(Map<String, dynamic> json) =>
      CloudflareZone(id: json['id'].toString(), name: json['name']?.toString() ?? '');
}

class TunnelRoute {
  final int id;
  final int tunnelId;
  final String zoneId;
  final String zoneName;
  final String hostname;
  final String serviceUrl;

  const TunnelRoute({
    required this.id,
    required this.tunnelId,
    required this.zoneId,
    required this.zoneName,
    required this.hostname,
    required this.serviceUrl,
  });

  factory TunnelRoute.fromJson(Map<String, dynamic> json) => TunnelRoute(
        id: json['id'] as int,
        tunnelId: (json['cloudflare_tunnel_id'] ?? 0) as int,
        zoneId: json['zone_id']?.toString() ?? '',
        zoneName: json['zone_name']?.toString() ?? '',
        hostname: json['hostname']?.toString() ?? '',
        serviceUrl: json['service_url']?.toString() ?? '',
      );

  String get publicUrl => 'https://$hostname';

  /// The part of [hostname] before the zone, e.g. "shop" for shop.example.com.
  String get subdomain {
    final suffix = '.$zoneName';
    return zoneName.isNotEmpty && hostname.endsWith(suffix)
        ? hostname.substring(0, hostname.length - suffix.length)
        : hostname.split('.').first;
  }
}

class TunnelConnection {
  final String? coloName;
  final DateTime? openedAt;
  final String? originIp;
  final String? clientVersion;
  final String? arch;

  const TunnelConnection({this.coloName, this.openedAt, this.originIp, this.clientVersion, this.arch});

  factory TunnelConnection.fromJson(Map<String, dynamic> json) => TunnelConnection(
        coloName: json['colo_name']?.toString(),
        openedAt: _date(json['opened_at']),
        originIp: json['origin_ip']?.toString(),
        clientVersion: json['client_version']?.toString(),
        arch: json['arch']?.toString(),
      );
}

enum TunnelStatus { healthy, degraded, inactive, down, deleted, unknown }

TunnelStatus parseTunnelStatus(String? value) => switch (value) {
      'healthy' => TunnelStatus.healthy,
      'degraded' => TunnelStatus.degraded,
      'inactive' => TunnelStatus.inactive,
      'down' => TunnelStatus.down,
      'deleted' => TunnelStatus.deleted,
      _ => TunnelStatus.unknown,
    };

class CloudflareTunnel {
  final int id;
  final String cfTunnelId;
  final String name;
  final TunnelStatus status;
  final DateTime? statusCheckedAt;
  final DateTime? createdAt;
  final int clientId;
  final String clientName;
  final int? applicationId;
  final String? applicationName;
  final List<TunnelRoute> routes;
  final List<TunnelConnection> connections;

  const CloudflareTunnel({
    required this.id,
    required this.cfTunnelId,
    required this.name,
    required this.status,
    required this.clientId,
    required this.clientName,
    this.statusCheckedAt,
    this.createdAt,
    this.applicationId,
    this.applicationName,
    this.routes = const [],
    this.connections = const [],
  });

  factory CloudflareTunnel.fromJson(Map<String, dynamic> json) {
    final client = json['client'] is Map ? json['client'] as Map : const {};
    final app = json['application'] is Map ? json['application'] as Map : null;
    return CloudflareTunnel(
      id: json['id'] as int,
      cfTunnelId: json['cf_tunnel_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      status: parseTunnelStatus(json['status']?.toString()),
      statusCheckedAt: _date(json['status_checked_at']),
      createdAt: _date(json['created_at']),
      clientId: (json['client_id'] ?? 0) as int,
      clientName: client['name']?.toString() ?? '',
      applicationId: json['application_id'] as int?,
      applicationName: app?['name']?.toString(),
      routes: ((json['routes'] as List?) ?? const [])
          .map((e) => TunnelRoute.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      connections: ((json['connections'] as List?) ?? const [])
          .map((e) => TunnelConnection.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  bool get isOnline => status == TunnelStatus.healthy || status == TunnelStatus.degraded;
}

class TunnelInstallInfo {
  final String downloadUrl;
  final String token;
  final String command;

  const TunnelInstallInfo({required this.downloadUrl, required this.token, required this.command});

  factory TunnelInstallInfo.fromJson(Map<String, dynamic> json) => TunnelInstallInfo(
        downloadUrl: json['download_url']?.toString() ?? '',
        token: json['token']?.toString() ?? '',
        command: json['command']?.toString() ?? '',
      );

  /// The command with the token hidden, for display.
  String get maskedCommand {
    if (token.isEmpty) return command;
    final shown = token.length > 6 ? token.substring(0, 6) : '';
    return command.replaceAll(token, '$shown${'•' * 24}');
  }
}
