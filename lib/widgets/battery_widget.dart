import 'package:flutter/material.dart';
import '../models/energy_data.dart';
import '../theme/app_theme.dart';

class BatteryWidget extends StatelessWidget {
  final EnergyData data;

  const BatteryWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final soc = data.batterySoc.clamp(0.0, 100.0);
    final color = soc > 50
        ? AppTheme.battery
        : soc > 20
            ? AppTheme.batteryMed
            : AppTheme.batteryLow;
    final power = data.batteryPowerW.abs();
    final isCharging = data.isBatteryCharging;
    final isDischarging = data.isBatteryDischarging;

    String statusText = 'Idle';
    IconData statusIcon = Icons.battery_full_rounded;
    if (isCharging) {
      statusText = 'Charging ${_fmtW(power)}';
      statusIcon = Icons.battery_charging_full_rounded;
    } else if (isDischarging) {
      statusText = 'Discharging ${_fmtW(power)}';
      statusIcon = Icons.battery_3_bar_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                'Battery',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(statusIcon, color: color, size: 14),
                  const SizedBox(width: 4),
                  Text(statusText,
                      style: TextStyle(color: color, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: soc / 100),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, __) => LinearProgressIndicator(
                      value: value,
                      minHeight: 14,
                      backgroundColor: AppTheme.cardBright,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${soc.toInt()}%',
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0%', style: _tickStyle),
              Text('25%', style: _tickStyle),
              Text('50%', style: _tickStyle),
              Text('75%', style: _tickStyle),
              Text('100%', style: _tickStyle),
            ],
          ),
        ],
      ),
    );
  }

  static const _tickStyle =
      TextStyle(color: AppTheme.textMuted, fontSize: 10);

  String _fmtW(double w) {
    if (w >= 1000) return '${(w / 1000).toStringAsFixed(1)} kW';
    return '${w.toInt()} W';
  }
}
