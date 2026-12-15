class AppLink {
  static const String server = "https://licenseactivation.softel.dz/api";


  // Dashboard
  // static const String dashboardStats = "$server/dashboard/stats";

  // Subscriptions
  static const String subscriptions = "$server/subscriptions";
  // Clients
  static const String clients = "$server/clients";

  // Applications
  static const String applications = "$server/applications";

  // Licenses
  static const String licenses = "$server/licenses";

  // Admin key check (the key itself is typed at login, see AdminSession)
  static const String adminPing = "$server/admin/ping";

  // Cloudflare tunnels
  static const String cloudflareZones = "$server/cloudflare/zones";
  static const String cloudflareTunnels = "$server/cloudflare/tunnels";

  // Gmail sender used for client emails. Pass at build time, never commit:
  // --dart-define=SMTP_USERNAME=... --dart-define=SMTP_PASSWORD=...
  static const String smtpUsername = String.fromEnvironment('SMTP_USERNAME');
  static const String smtpPassword = String.fromEnvironment('SMTP_PASSWORD');
}
