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

  /// Copies cloudflared.exe to the clipboard as a file. When null the card
  /// shows a download link instead.
  final VoidCallback? onCopyInstaller;
  final bool installerBusy;

  /// The client's AnyDesk ID field and Open button, shown in step 2.
  final Widget? anyDesk;

  const InstallCard({
    super.key,
    required this.info,
    required this.loading,
    required this.showToken,
    required this.onLoad,
    required this.onToggleToken,
    this.onCopyInstaller,
    this.installerBusy = false,
    this.anyDesk,
  });

  @override
  Widget build(BuildContext context) {
    return Panel(
      title: 'Install on the client PC (Windows)',
      subtitle: 'Done once per PC, usually through AnyDesk',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Step(
            n: 1,
            text: onCopyInstaller != null
                ? 'Copy cloudflared.exe. It is put on the clipboard as a file, ready to paste on the client PC.'
                : 'Download cloudflared on the client PC, rename it to cloudflared.exe and put it in a folder, e.g. C:\\cloudflared.',
            child: onCopyInstaller != null
                ? AppButton(
                    key: const Key('install-copy-exe'),
                    label: installerBusy ? 'Preparing cloudflared.exe…' : 'Copy cloudflared.exe',
                    icon: Icons.file_copy_outlined,
                    loading: installerBusy,
                    onPressed: installerBusy ? null : onCopyInstaller,
                  )
                : (info != null
                    ? AppButton(
                        label: 'Download cloudflared.exe',
                        icon: Icons.download_rounded,
                        onPressed: () => launchUrl(Uri.parse(info!.downloadUrl)),
                      )
                    : null),
          ),
          _Step(
            n: 2,
            text: anyDesk != null
                ? 'Open AnyDesk on the client PC, then press Ctrl+V in a folder such as C:\\cloudflared to paste the file.'
                : 'Put cloudflared.exe in a folder on the client PC, e.g. C:\\cloudflared.',
            child: anyDesk,
          ),
          _Step(
            n: 3,
            text: 'Copy the install command. On the client PC open Command Prompt as administrator '
                '(right-click › Run as administrator) in that folder, paste the command and press Enter. '
                'The tunnel starts as a Windows service and restarts with the PC.',
            child: info == null
                ? AppButton(
                    key: const Key('install-load'),
                    label: 'Get install command',
                    icon: Icons.terminal_rounded,
                    kind: ButtonKind.primary,
                    loading: loading,
                    onPressed: onLoad,
                  )
                : _command(context),
          ),
          const _Step(n: 4, text: 'Wait a few seconds: the status above turns Healthy when the PC is connected.', last: true),
          if (info != null) ...[
            const SizedBox(height: Space.x4),
            const InlineAlert(
              tone: Tone.warning,
              message: 'The token gives access to this tunnel. Send it only to the client, never post it publicly.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _command(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Container(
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
            kind: ButtonKind.primary,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: info!.command));
              AppNotify.show('Command copied', 'Paste it on the client PC. Treat it like a password.', tone: Tone.success);
            },
          ),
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
  final Widget? child;
  const _Step({required this.n, required this.text, this.last = false, this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : Space.x4),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: t.bodySecondary),
                  if (child != null) ...[const SizedBox(height: Space.x3), child!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
