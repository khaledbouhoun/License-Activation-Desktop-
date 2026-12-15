import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:softel_control/core/constant/app_theme.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// How to install the tunnel on the client's Windows PC.
/// The token is masked until "Show" is pressed and never stored.
class InstallCard extends StatelessWidget {
  final TunnelInstallInfo? info;
  final bool loading;
  final bool showToken;
  final VoidCallback onLoad;
  final VoidCallback onToggleToken;

  const InstallCard({
    super.key,
    required this.info,
    required this.loading,
    required this.showToken,
    required this.onLoad,
    required this.onToggleToken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Install on the client PC (Windows)',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          const _Step(n: 1, text: 'Download cloudflared on the client PC, rename it to cloudflared.exe and put it in a folder, e.g. C:\\cloudflared.'),
          const _Step(n: 2, text: 'Open Command Prompt as administrator (right-click › Run as administrator) in that folder.'),
          const _Step(n: 3, text: 'Paste the command below and press Enter. The tunnel starts as a Windows service and restarts with the PC.'),
          const _Step(n: 4, text: 'Wait a few seconds: the status above turns Healthy when the PC is connected.'),
          const SizedBox(height: 12),
          if (info == null)
            ElevatedButton.icon(
              key: const Key('install-load'),
              onPressed: loading ? null : onLoad,
              icon: loading
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.terminal),
              label: const Text('Get install command'),
            )
          else ...[
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(info!.downloadUrl)),
                  icon: const Icon(Icons.download),
                  label: const Text('Download cloudflared.exe'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                showToken ? info!.command : info!.maskedCommand,
                key: const Key('install-command'),
                style: const TextStyle(fontFamily: 'Consolas', color: AppTheme.primaryBlueLight, fontSize: 13),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  key: const Key('install-toggle'),
                  onPressed: onToggleToken,
                  icon: Icon(showToken ? Icons.visibility_off : Icons.visibility),
                  label: Text(showToken ? 'Hide' : 'Show'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  key: const Key('install-copy'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: info!.command));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Command copied. Treat it like a password.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy command'),
                ),
              ],
            ),
            const Text(
              'The token gives access to this tunnel. Send it only to the client, never post it publicly.',
              style: TextStyle(color: AppTheme.warningOrange, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String text;
  const _Step({required this.n, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$n.  ', style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold)),
          Expanded(child: Text(text, style: const TextStyle(color: AppTheme.textSecondary))),
        ],
      ),
    );
  }
}
