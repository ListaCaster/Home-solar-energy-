import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/energy_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/battery_widget.dart';
import '../widgets/power_flow_diagram.dart';
import '../widgets/today_stats_row.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      const _DashboardTab(),
      const HistoryScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wb_sunny_rounded,
                color: AppTheme.solar, size: 20),
            const SizedBox(width: 8),
            const Text('Solar Energy'),
          ],
        ),
        actions: [
          _ConnectionBadge(),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: screens[_tab],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'History',
          ),
        ],
      ),
    );
  }
}

// ── Connection status badge ───────────────────────────────────────────────────

class _ConnectionBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = context.watch<EnergyProvider>().status;
    Color color;
    IconData icon;
    String tooltip;

    switch (status) {
      case ConnectionStatus.connected:
        color = AppTheme.success;
        icon = Icons.wifi;
        tooltip = 'Connected';
      case ConnectionStatus.connecting:
        color = AppTheme.solar;
        icon = Icons.wifi_find;
        tooltip = 'Connecting…';
      case ConnectionStatus.error:
        color = AppTheme.error;
        icon = Icons.wifi_off;
        tooltip = 'Connection error';
      case ConnectionStatus.disconnected:
        color = AppTheme.textMuted;
        icon = Icons.wifi_off;
        tooltip = 'Disconnected';
    }

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tooltip(
        message: tooltip,
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

// ── Main dashboard tab ────────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EnergyProvider>();
    final data = provider.data;

    if (provider.status == ConnectionStatus.connecting) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.solar),
            SizedBox(height: 16),
            Text('Connecting to Home Assistant…',
                style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    if (provider.status == ConnectionStatus.error && !data.isConnected) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, color: AppTheme.error, size: 56),
              const SizedBox(height: 16),
              const Text('Could not connect',
                  style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                provider.errorMessage ?? 'Check your Home Assistant URL and token.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => context.read<EnergyProvider>().refresh(),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final fmtTime = DateFormat('HH:mm:ss');

    return RefreshIndicator(
      color: AppTheme.solar,
      backgroundColor: AppTheme.card,
      onRefresh: () => context.read<EnergyProvider>().refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Last updated
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Icon(Icons.update, color: AppTheme.textMuted, size: 13),
              const SizedBox(width: 4),
              Text(
                'Updated ${fmtTime.format(data.lastUpdated)}',
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Power flow diagram
          PowerFlowDiagram(data: data),
          const SizedBox(height: 16),
          // Battery
          BatteryWidget(data: data),
          const SizedBox(height: 16),
          // Today stats
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'TODAY',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
          TodayStatsRow(data: data),
          const SizedBox(height: 20),
          // Self-sufficiency & self-consumption metrics
          _MetricsRow(data: data),
        ],
      ),
    );
  }
}

// ── Self-sufficiency / self-consumption row ───────────────────────────────────

class _MetricsRow extends StatelessWidget {
  final dynamic data;

  const _MetricsRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final totalConsumption = data.todayLoadKwh;
    final selfSufficiency = totalConsumption > 0
        ? ((totalConsumption - data.todayImportKwh) / totalConsumption * 100)
            .clamp(0.0, 100.0)
        : 0.0;

    final totalGeneration = data.todayPvKwh;
    final selfConsumption = totalGeneration > 0
        ? ((totalGeneration - data.todayExportKwh) / totalGeneration * 100)
            .clamp(0.0, 100.0)
        : 0.0;

    return Row(
      children: [
        _MetricCard(
          label: 'Self-sufficiency',
          value: selfSufficiency,
          icon: Icons.shield_rounded,
          color: AppTheme.battery,
          tooltip: 'How much of your consumption came from solar/battery',
        ),
        const SizedBox(width: 10),
        _MetricCard(
          label: 'Self-consumption',
          value: selfConsumption,
          icon: Icons.home_rounded,
          color: AppTheme.solar,
          tooltip: 'How much of your solar generation you used directly',
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final String tooltip;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11)),
                    Text('${value.toStringAsFixed(0)}%',
                        style: TextStyle(
                            color: color,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  value: value / 100,
                  strokeWidth: 4,
                  backgroundColor: AppTheme.cardBright,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
