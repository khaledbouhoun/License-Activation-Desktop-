import 'package:flutter/material.dart';
import 'package:softel_control/view/anydesk/anydesk_connect_panel.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Sidebar page for opening AnyDesk sessions to client PCs.
class RemoteSupportView extends StatelessWidget {
  const RemoteSupportView({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      scrollable: true,
      header: const PageHeader(
        title: 'Remote support',
        subtitle: 'Open an AnyDesk session to a client PC.',
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: const Panel(
            title: 'Connect with AnyDesk',
            subtitle: 'The person at the client PC has to accept the session in AnyDesk.',
            child: AnyDeskConnectPanel(autofocus: true),
          ),
        ),
      ),
    );
  }
}

/// The connect panel in a dialog, opened from a client row.
class AnyDeskConnectDialog extends StatelessWidget {
  const AnyDeskConnectDialog({super.key, required this.clientName});
  final String clientName;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Connect to $clientName',
      description: 'Enter the AnyDesk ID shown on the client PC. They have to accept the session.',
      width: 560,
      child: const AnyDeskConnectPanel(autofocus: true, showRecent: true),
    );
  }
}
