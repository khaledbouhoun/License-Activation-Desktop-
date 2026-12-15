import 'package:flutter/material.dart';
import 'package:softel_control/core/constant/app_theme.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';

class TunnelStatusChip extends StatelessWidget {
  final TunnelStatus status;
  const TunnelStatusChip({super.key, required this.status});

  static (String, Color) style(TunnelStatus s) => switch (s) {
        TunnelStatus.healthy => ('Healthy', AppTheme.successGreen),
        TunnelStatus.degraded => ('Degraded', AppTheme.warningOrange),
        TunnelStatus.inactive => ('Not installed', AppTheme.textTertiary),
        TunnelStatus.down => ('Down', AppTheme.errorRed),
        TunnelStatus.deleted => ('Deleted in Cloudflare', AppTheme.errorRed),
        TunnelStatus.unknown => ('Unknown', AppTheme.textTertiary),
      };

  @override
  Widget build(BuildContext context) {
    final (label, color) = style(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
