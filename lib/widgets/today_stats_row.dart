import 'package:flutter/material.dart';
import '../models/energy_data.dart';
import '../theme/app_theme.dart';

class TodayStatsRow extends StatelessWidget {
  final EnergyData data;

  const TodayStatsRow({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          icon: Icons.wb_sunny_rounded,
          label: 'Generated',
          value: data.todayPvKwh,
          color: AppTheme.solar,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.home_rounded,
          label: 'Consumed',
          value: data.todayLoadKwh,
          color: AppTheme.home,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.download_rounded,
          label: 'Imported',
          value: data.todayImportKwh,
          color: AppTheme.grid,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.upload_rounded,
          label: 'Exported',
          value: data.todayExportKwh,
          color: AppTheme.gridExport,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 600),
              builder: (_, v, __) => Text(
                v.toStringAsFixed(1),
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Text('kWh',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
