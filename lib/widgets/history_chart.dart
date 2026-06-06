import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/energy_data.dart';
import '../theme/app_theme.dart';

enum HistorySeries { solar, load, import_, export_ }

class HistoryChart extends StatefulWidget {
  final List<EnergyHistoryPoint> history;

  const HistoryChart({super.key, required this.history});

  @override
  State<HistoryChart> createState() => _HistoryChartState();
}

class _HistoryChartState extends State<HistoryChart> {
  final Set<HistorySeries> _visible = {
    HistorySeries.solar,
    HistorySeries.load,
    HistorySeries.import_,
    HistorySeries.export_,
  };

  @override
  Widget build(BuildContext context) {
    if (widget.history.isEmpty) {
      return const Center(
        child: Text('No history data',
            style: TextStyle(color: AppTheme.textSecondary)),
      );
    }

    return Column(
      children: [
        _Legend(visible: _visible, onToggle: _toggle),
        const SizedBox(height: 16),
        Expanded(child: _buildChart()),
      ],
    );
  }

  void _toggle(HistorySeries s) {
    setState(() {
      if (_visible.contains(s)) {
        if (_visible.length > 1) _visible.remove(s);
      } else {
        _visible.add(s);
      }
    });
  }

  Widget _buildChart() {
    final fmt = DateFormat('d/M');
    final history = widget.history;

    List<BarChartGroupData> groups = [];
    for (int i = 0; i < history.length; i++) {
      final p = history[i];
      final rods = <BarChartRodData>[];
      int rodIdx = 0;

      if (_visible.contains(HistorySeries.solar)) {
        rods.add(_rod(rodIdx++, p.pvKwh, AppTheme.solar));
      }
      if (_visible.contains(HistorySeries.load)) {
        rods.add(_rod(rodIdx++, p.loadKwh, AppTheme.home));
      }
      if (_visible.contains(HistorySeries.import_)) {
        rods.add(_rod(rodIdx++, p.importKwh, AppTheme.grid));
      }
      if (_visible.contains(HistorySeries.export_)) {
        rods.add(_rod(rodIdx++, p.exportKwh, AppTheme.gridExport));
      }

      groups.add(BarChartGroupData(x: i, barRods: rods, barsSpace: 2));
    }

    final maxY = history
        .expand((p) => [p.pvKwh, p.loadKwh, p.importKwh, p.exportKwh])
        .fold<double>(0, (a, b) => a > b ? a : b);
    final yMax = ((maxY * 1.2) / 5).ceil() * 5.0;

    return BarChart(
      BarChartData(
        barGroups: groups,
        maxY: yMax == 0 ? 10 : yMax,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (v) => FlLine(
            color: AppTheme.border,
            strokeWidth: 0.8,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(0),
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 10),
              ),
            ),
          ),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= history.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    fmt.format(history[idx].date),
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppTheme.cardBright,
            getTooltipItem: (group, _, rod, rodIdx) {
              final p = history[group.x.toInt()];
              final series = _visibleList();
              if (rodIdx >= series.length) return null;
              final s = series[rodIdx];
              final val = _seriesValue(p, s);
              return BarTooltipItem(
                '${_seriesLabel(s)}\n',
                TextStyle(
                    color: _seriesColor(s),
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
                children: [
                  TextSpan(
                    text: '${val.toStringAsFixed(2)} kWh',
                    style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.normal,
                        fontSize: 12),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<HistorySeries> _visibleList() => HistorySeries.values
      .where((s) => _visible.contains(s))
      .toList();

  double _seriesValue(EnergyHistoryPoint p, HistorySeries s) => switch (s) {
        HistorySeries.solar => p.pvKwh,
        HistorySeries.load => p.loadKwh,
        HistorySeries.import_ => p.importKwh,
        HistorySeries.export_ => p.exportKwh,
      };

  String _seriesLabel(HistorySeries s) => switch (s) {
        HistorySeries.solar => 'Solar',
        HistorySeries.load => 'Consumed',
        HistorySeries.import_ => 'Imported',
        HistorySeries.export_ => 'Exported',
      };

  Color _seriesColor(HistorySeries s) => switch (s) {
        HistorySeries.solar => AppTheme.solar,
        HistorySeries.load => AppTheme.home,
        HistorySeries.import_ => AppTheme.grid,
        HistorySeries.export_ => AppTheme.gridExport,
      };

  BarChartRodData _rod(int idx, double value, Color color) => BarChartRodData(
        toY: value,
        color: color,
        width: 6,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        backDrawRodData: BackgroundBarChartRodData(
          show: true,
          toY: 0,
          color: Colors.transparent,
        ),
      );
}

class _Legend extends StatelessWidget {
  final Set<HistorySeries> visible;
  final ValueChanged<HistorySeries> onToggle;

  const _Legend({required this.visible, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    const items = [
      (HistorySeries.solar, 'Solar', AppTheme.solar),
      (HistorySeries.load, 'Consumed', AppTheme.home),
      (HistorySeries.import_, 'Imported', AppTheme.grid),
      (HistorySeries.export_, 'Exported', AppTheme.gridExport),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items
          .map((item) => GestureDetector(
                onTap: () => onToggle(item.$1),
                child: AnimatedOpacity(
                  opacity: visible.contains(item.$1) ? 1.0 : 0.35,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: item.$3.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: item.$3.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: item.$3,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(item.$2,
                            style: TextStyle(
                                color: item.$3,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }
}
