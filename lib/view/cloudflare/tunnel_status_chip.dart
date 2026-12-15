import 'package:flutter/material.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/widget/ui/ui.dart';

class TunnelStatusChip extends StatelessWidget {
  final TunnelStatus status;
  const TunnelStatusChip({super.key, required this.status});

  static (String, Tone) style(TunnelStatus s) => switch (s) {
    TunnelStatus.healthy => ('Healthy', Tone.success),
    TunnelStatus.degraded => ('Degraded', Tone.warning),
    TunnelStatus.inactive => ('Not installed', Tone.neutral),
    TunnelStatus.down => ('Down', Tone.danger),
    TunnelStatus.deleted => ('Deleted in Cloudflare', Tone.danger),
    TunnelStatus.unknown => ('Unknown', Tone.neutral),
  };

  @override
  Widget build(BuildContext context) {
    final (label, tone) = style(status);
    return StatusBadge(label: label, tone: tone);
  }
}
