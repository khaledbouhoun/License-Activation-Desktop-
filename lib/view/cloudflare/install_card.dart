import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/widget/ui/ui.dart';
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
    final c = context.colors;
    final t = context.text;
    return Panel(
      title: 'Install on the client PC (Windows)',
      subtitle: 'Four steps, done once per PC',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Step(
            n: 1,
            text: 'Download cloudflared on the client PC, rename it to cloudflared.exe and put it in a folder, e.g. C:\\cloudflared.',
          ),
          const _Step(
            n: 2,
            text: 'Open Command Prompt as administrator (right-click › Run as administrator) in that folder.',
          ),
          const _Step(
            n: 3,
            text: 'Paste the command below and press Enter. The tunnel starts as a Windows service and restarts with the PC.',
          ),
          const _Step(n: 4, text: 'Wait a few seconds: the status above turns Healthy when the PC is connected.', last: true),
          const SizedBox(height: Space.x4),
          if (info == null)
            AppButton(
              key: const Key('install-load'),
              label: 'Get install command',
              icon: Icons.terminal_rounded,
              kind: ButtonKind.primary,
              loading: loading,
              onPressed: onLoad,
            )
          else ...[
            AppButton(
              label: 'Download cloudflared.exe',
              icon: Icons.download_rounded,
              onPressed: () => launchUrl(Uri.parse(info!.downloadUrl)),
            ),
            const SizedBox(height: Space.x3),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x2, Space.x3),
              decoration: BoxDecoration(
                color: c.surfaceSunken,
                borderRadius: Radii.smAll,
                border: Border.all(color: c.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('>', style: t.mono.copyWith(color: c.textTertiary)),
                  ),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: SelectableText(
                      showToken ? info!.command : info!.maskedCommand,
                      key: const Key('install-command'),
                      style: t.mono,
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  AppButton(
                    key: const Key('install-toggle'),
                    label: showToken ? 'Hide' : 'Show',
                    icon: showToken ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    kind: ButtonKind.ghost,
                    onPressed: onToggleToken,
                  ),
                  AppButton(
                    key: const Key('install-copy'),
                    label: 'Copy command',
                    icon: Icons.copy_rounded,
                    kind: ButtonKind.ghost,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: info!.command));
                      AppNotify.show('Command copied', 'Treat it like a password.', tone: Tone.success);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.x3),
            const InlineAlert(
              tone: Tone.warning,
              message: 'The token gives access to this tunnel. Send it only to the client, never post it publicly.',
            ),
          ],
        ],
      ),
    );
  }
}

/// One numbered step. These are a real sequence, so they are numbered.
class _Step extends StatelessWidget {
  final int n;
  final String text;
  final bool last;
  const _Step({required this.n, required this.text, this.last = false});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : Space.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              shape: BoxShape.circle,
              border: Border.all(color: c.border),
            ),
            child: Text('$n', style: t.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: t.bodySecondary),
            ),
          ),
        ],
      ),
    );
  }
}
