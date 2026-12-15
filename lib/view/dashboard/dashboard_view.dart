import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/view/subscription/add_subscription_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const LoadingState(label: 'Loading the overview…');
      }

      return Column(
        children: [
          RefreshBar(active: controller.isRefreshing.value),
          Expanded(
            child: PageScaffold(
              scrollable: true,
              header: PageHeader(
                title: 'Dashboard',
                subtitle: 'Licences, subscriptions and clients at a glance',
                actions: [
                  AppIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh',
                    onPressed: controller.isRefreshing.value ? null : controller.refreshDashboard,
                  ),
                  AppButton(
                    label: 'Clients',
                    icon: Icons.people_alt_outlined,
                    onPressed: () => controller.changeNavigation('/clients'),
                  ),
                  AppButton(
                    label: 'Applications',
                    icon: Icons.widgets_outlined,
                    onPressed: () => controller.changeNavigation('/applications'),
                  ),
                  AppButton(
                    label: 'New subscription',
                    icon: Icons.add_rounded,
                    kind: ButtonKind.primary,
                    onPressed: () => Get.dialog(const AddEditSubscriptionDialog()),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _summaryStrip(context),
                  const SizedBox(height: Space.x4),
                  _twoUp(
                    left: _monthlySubscriptions(context),
                    right: _statusDistribution(context),
                    leftFlex: 3,
                    rightFlex: 2,
                  ),
                  const SizedBox(height: Space.x4),
                  _twoUp(
                    left: _byApplication(context),
                    right: _monthlyActivations(context),
                    leftFlex: 2,
                    rightFlex: 3,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  /// Two panels side by side, stacked when the window is narrow.
  Widget _twoUp({required Widget left, required Widget right, required int leftFlex, required int rightFlex}) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 900) {
          return Column(children: [left, const SizedBox(height: Space.x4), right]);
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: leftFlex, child: left),
              const SizedBox(width: Space.x4),
              Expanded(flex: rightFlex, child: right),
            ],
          ),
        );
      },
    );
  }

  // ─── Summary ────────────────────────────────────────────────────────────────

  void _openSubscriptions(String status) {
    if (Get.isRegistered<SubscriptionController>()) {
      Get.find<SubscriptionController>().changeFilterStatus(status);
    }
    controller.changeNavigation('/subscriptions');
  }

  Widget _summaryStrip(BuildContext context) {
    final c = context.colors;
    final stats = [
      _Stat(
        label: 'Active licences',
        value: controller.totalActiveLicenses.value.toString(),
        note: '+${controller.newActivations.value} this month',
        tone: Tone.success,
        onTap: () => _openSubscriptions('current'),
        tooltip: 'Open current subscriptions',
      ),
      _Stat(
        label: 'Expiring soon',
        value: controller.nearExpiryLicenses.value.toString(),
        note: 'Within 30 days',
        tone: Tone.warning,
        onTap: () => _openSubscriptions('warning'),
        tooltip: 'Open subscriptions that expire soon',
      ),
      _Stat(
        label: 'Expired',
        value: controller.expiredSubscriptions.value.toString(),
        note: 'Need renewal',
        tone: Tone.danger,
        onTap: () => _openSubscriptions('expired'),
        tooltip: 'Open expired subscriptions',
      ),
      _Stat(
        label: 'Clients',
        value: controller.totalClients.value.toString(),
        note: '${controller.totalApplications.value} applications',
        tone: Tone.neutral,
        onTap: () => controller.changeNavigation('/clients'),
        tooltip: 'Open clients',
      ),
      _Stat(
        label: 'Renewal rate',
        value: '${controller.renewalRate.value.toStringAsFixed(1)}%',
        note: 'Active out of all subscriptions',
        tone: controller.renewalRate.value >= 70 ? Tone.success : Tone.warning,
      ),
    ];

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: c.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final perRow = box.maxWidth >= 1000 ? 5 : (box.maxWidth >= 640 ? 3 : 2);
          final width = box.maxWidth / perRow;
          return Wrap(
            children: [
              for (var i = 0; i < stats.length; i++)
                SizedBox(
                  width: width,
                  child: _StatCell(
                    stat: stats[i],
                    showRightBorder: (i + 1) % perRow != 0 && i != stats.length - 1,
                    showBottomBorder: i < stats.length - (stats.length % perRow == 0 ? perRow : stats.length % perRow),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ─── Charts ─────────────────────────────────────────────────────────────────

  Widget _monthlySubscriptions(BuildContext context) {
    final c = context.colors;
    return Panel(
      title: 'New subscriptions',
      subtitle: 'Last 7 months',
      padding: const EdgeInsets.fromLTRB(Space.x3, Space.x4, Space.x5, Space.x4),
      child: SizedBox(
        height: 230,
        child: _lineChart(
          context,
          data: controller.monthlyActivations,
          labels: controller.last7MonthLabels,
          color: c.accent,
          unit: 'subscriptions',
        ),
      ),
    );
  }

  Widget _monthlyActivations(BuildContext context) {
    final c = context.colors;
    return Panel(
      title: 'Licence activations',
      subtitle: 'Devices activated per month, last 7 months',
      padding: const EdgeInsets.fromLTRB(Space.x3, Space.x4, Space.x5, Space.x4),
      child: SizedBox(
        height: 220,
        child: _lineChart(
          context,
          data: controller.monthlyActivationslicenses,
          labels: controller.last7MonthLabels,
          color: c.success,
          unit: 'activations',
        ),
      ),
    );
  }

  Widget _lineChart(
    BuildContext context, {
    required List<double> data,
    required List<String> labels,
    required Color color,
    required String unit,
  }) {
    final c = context.colors;
    final t = context.text;
    if (data.isEmpty || data.every((v) => v == 0)) {
      return const EmptyState(compact: true, icon: Icons.show_chart_rounded, title: 'No data for this period yet');
    }
    final maxY = math.max(4.0, (data.reduce(math.max) * 1.25).ceilToDouble());
    final axis = t.caption.copyWith(fontFeatures: Fonts.tabular);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY / 4).clamp(1, double.infinity),
          getDrawingHorizontalLine: (_) => FlLine(color: c.chartGrid, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              interval: (maxY / 4).clamp(1, double.infinity),
              getTitlesWidget: (val, meta) => val == meta.max
                  ? const SizedBox()
                  : Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(val.toInt().toString(), style: axis, textAlign: TextAlign.right),
                    ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= labels.length || val != idx.toDouble()) return const SizedBox();
                return Padding(padding: const EdgeInsets.only(top: 8), child: Text(labels[idx], style: axis));
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineTouchData: LineTouchData(
          getTouchedSpotIndicator: (bar, spots) => [
            for (final _ in spots)
              TouchedSpotIndicatorData(
                FlLine(color: c.borderStrong, strokeWidth: 1, dashArray: [3, 3]),
                FlDotData(
                  getDotPainter: (spot, pct, bar, idx) =>
                      FlDotCirclePainter(radius: 4, color: color, strokeWidth: 2, strokeColor: c.surface),
                ),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => c.tooltip,
            tooltipBorderRadius: BorderRadius.circular(Radii.xs),
            tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${labels[s.x.toInt()]}: ${s.y.toInt()} $unit',
                  t.caption.copyWith(color: c.tooltipText, fontWeight: FontWeight.w500),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(data.length, (i) => FlSpot(i.toDouble(), data[i])),
            isCurved: true,
            curveSmoothness: 0.25,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 2,
            dotData: FlDotData(
              getDotPainter: (spot, pct, bar, idx) =>
                  FlDotCirclePainter(radius: 2.5, color: color, strokeWidth: 0, strokeColor: color),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
      duration: Motion.slow,
    );
  }

  /// Share of current / warning / expired as one stacked bar with a legend.
  Widget _statusDistribution(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final current = controller.statusCurrent.value;
    final warning = controller.statusWarning.value;
    final expired = controller.statusExpired.value;
    final total = current + warning + expired;

    final parts = [
      ('Current', current, Tone.success, 'current'),
      ('Expiring soon', warning, Tone.warning, 'warning'),
      ('Expired', expired, Tone.danger, 'expired'),
    ];

    return Panel(
      title: 'Subscription status',
      subtitle: total == 0 ? 'No subscriptions yet' : '$total subscriptions in total',
      child: total == 0
          ? const SizedBox(
              height: 200,
              child: EmptyState(compact: true, icon: Icons.donut_large_rounded, title: 'Nothing to show yet'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Space.x2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.xs),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      children: [
                        for (final p in parts.where((p) => p.$2 > 0))
                          Expanded(
                            flex: p.$2,
                            child: Container(
                              margin: EdgeInsets.only(right: p == parts.lastWhere((q) => q.$2 > 0) ? 0 : 2),
                              color: c.toneColor(p.$3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.x5),
                for (final p in parts)
                  Hoverable(
                    cursor: SystemMouseCursors.click,
                    builder: (context, hovered) => GestureDetector(
                      onTap: () => _openSubscriptions(p.$4),
                      child: AnimatedContainer(
                        duration: hoverDuration,
                        padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 9),
                        decoration: BoxDecoration(
                          color: hovered ? c.hover : Colors.transparent,
                          borderRadius: Radii.smAll,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: c.toneColor(p.$3), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(p.$1, style: t.body)),
                            Text('${p.$2}', style: t.bodyStrong.copyWith(fontFeatures: Fonts.tabular)),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '${((p.$2 / total) * 100).toStringAsFixed(0)}%',
                                textAlign: TextAlign.right,
                                style: t.bodySecondary.copyWith(fontFeatures: Fonts.tabular),
                              ),
                            ),
                            const SizedBox(width: Space.x1),
                            Icon(Icons.chevron_right_rounded, size: 16, color: hovered ? c.textSecondary : Colors.transparent),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _byApplication(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final counts = controller.appSubscriptionCounts;
    final names = controller.appNames;

    return Panel(
      title: 'Subscriptions by application',
      subtitle: 'Top applications',
      padding: const EdgeInsets.fromLTRB(Space.x3, Space.x4, Space.x5, Space.x4),
      child: SizedBox(
        height: 220,
        child: counts.isEmpty
            ? const EmptyState(compact: true, icon: Icons.bar_chart_rounded, title: 'No subscriptions yet')
            : Builder(
                builder: (context) {
                  final maxY = math.max(4.0, (counts.reduce(math.max) * 1.25).ceilToDouble());
                  final axis = t.caption.copyWith(fontFeatures: Fonts.tabular);
                  return BarChart(
                    BarChartData(
                      maxY: maxY,
                      minY: 0,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (maxY / 4).clamp(1, double.infinity),
                        getDrawingHorizontalLine: (_) => FlLine(color: c.chartGrid, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= names.length) return const SizedBox();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  width: 90,
                                  child: Text(
                                    names[idx],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: axis,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: (maxY / 4).clamp(1, double.infinity),
                            getTitlesWidget: (val, meta) => val == meta.max
                                ? const SizedBox()
                                : Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(val.toInt().toString(), style: axis, textAlign: TextAlign.right),
                                  ),
                          ),
                        ),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => c.tooltip,
                          tooltipBorderRadius: BorderRadius.circular(Radii.xs),
                          tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          getTooltipItem: (group, gIdx, rod, rIdx) => BarTooltipItem(
                            '${rod.toY.toInt()} subscriptions',
                            t.caption.copyWith(color: c.tooltipText, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      barGroups: List.generate(
                        counts.length,
                        (i) => BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: counts[i],
                              width: 18,
                              color: c.accent,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xs)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    duration: Motion.slow,
                  );
                },
              ),
      ),
    );
  }
}

// ─── Summary cells ────────────────────────────────────────────────────────────

class _Stat {
  const _Stat({required this.label, required this.value, required this.note, required this.tone, this.onTap, this.tooltip});
  final String label;
  final String value;
  final String note;
  final Tone tone;
  final VoidCallback? onTap;
  final String? tooltip;
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.stat, required this.showRightBorder, required this.showBottomBorder});
  final _Stat stat;
  final bool showRightBorder;
  final bool showBottomBorder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    Widget cell = Hoverable(
      cursor: stat.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      builder: (context, hovered) => GestureDetector(
        onTap: stat.onTap,
        child: AnimatedContainer(
          duration: hoverDuration,
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x4, Space.x4),
          decoration: BoxDecoration(
            color: hovered && stat.onTap != null ? c.hover : Colors.transparent,
            border: Border(
              right: showRightBorder ? BorderSide(color: c.border) : BorderSide.none,
              bottom: showBottomBorder ? BorderSide(color: c.border) : BorderSide.none,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (stat.tone != Tone.neutral) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: c.toneColor(stat.tone), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: Space.x2),
                  ],
                  Expanded(child: Text(stat.label, style: t.label, overflow: TextOverflow.ellipsis)),
                  if (stat.onTap != null)
                    Icon(Icons.arrow_outward_rounded, size: 14, color: hovered ? c.textSecondary : Colors.transparent),
                ],
              ),
              const SizedBox(height: Space.x3),
              Text(stat.value, style: t.stat),
              const SizedBox(height: Space.x1),
              Text(stat.note, style: t.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
    if (stat.tooltip != null) cell = Tooltip(message: stat.tooltip!, child: cell);
    return cell;
  }
}
