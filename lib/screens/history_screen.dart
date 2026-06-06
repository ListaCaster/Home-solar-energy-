import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/energy_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/history_chart.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _days = 7;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnergyProvider>().fetchHistory(_days);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EnergyProvider>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period selector
          Row(
            children: [
              const Text('Period:',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
              const SizedBox(width: 12),
              ...[7, 14, 30].map(
                (d) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _PeriodChip(
                    label: d == 7
                        ? '7 days'
                        : d == 14
                            ? '14 days'
                            : '30 days',
                    selected: _days == d,
                    onTap: () {
                      setState(() => _days = d);
                      context.read<EnergyProvider>().fetchHistory(d);
                    },
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                color: AppTheme.textSecondary,
                onPressed: () =>
                    context.read<EnergyProvider>().fetchHistory(_days),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (provider.historyLoading)
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.solar),
                    SizedBox(height: 12),
                    Text('Loading history…',
                        style: TextStyle(color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            )
          else ...[
            _SummaryRow(history: provider.history),
            const SizedBox(height: 16),
            Expanded(
              child: HistoryChart(history: provider.history),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip(
      {required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.solar.withOpacity(0.2)
              : AppTheme.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.solar : AppTheme.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.solar : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight:
                selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final List history;

  const _SummaryRow({required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();

    double totalPv = 0, totalLoad = 0, totalImport = 0, totalExport = 0;
    for (final p in history) {
      totalPv += (p.pvKwh as double);
      totalLoad += (p.loadKwh as double);
      totalImport += (p.importKwh as double);
      totalExport += (p.exportKwh as double);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          _Sum('Generated', totalPv, AppTheme.solar),
          _divider(),
          _Sum('Consumed', totalLoad, AppTheme.home),
          _divider(),
          _Sum('Imported', totalImport, AppTheme.grid),
          _divider(),
          _Sum('Exported', totalExport, AppTheme.gridExport),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        height: 30,
        width: 1,
        color: AppTheme.border,
        margin: const EdgeInsets.symmetric(horizontal: 8),
      );
}

class _Sum extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _Sum(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text('${value.toStringAsFixed(0)} kWh',
              style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted, fontSize: 10)),
        ],
      ),
    );
  }
}
