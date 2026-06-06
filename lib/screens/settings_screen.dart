import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ha_settings.dart';
import '../providers/settings_provider.dart';
import '../services/home_assistant_service.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';

class SettingsScreen extends StatefulWidget {
  final bool isFirstRun;
  const SettingsScreen({super.key, this.isFirstRun = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _testing = false;
  String? _testResult;
  bool _testSuccess = false;
  bool _obscureToken = true;

  late TextEditingController _urlCtrl;
  late TextEditingController _tokenCtrl;
  late TextEditingController _pvCtrl;
  late TextEditingController _loadCtrl;
  late TextEditingController _batteryCtrl;
  late TextEditingController _gridCtrl;
  late TextEditingController _socCtrl;
  late TextEditingController _todayPvCtrl;
  late TextEditingController _todayLoadCtrl;
  late TextEditingController _todayImportCtrl;
  late TextEditingController _todayExportCtrl;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsProvider>().settings;
    _urlCtrl = TextEditingController(text: s.baseUrl);
    _tokenCtrl = TextEditingController(text: s.accessToken);
    _pvCtrl = TextEditingController(text: s.pvPowerEntity);
    _loadCtrl = TextEditingController(text: s.loadPowerEntity);
    _batteryCtrl = TextEditingController(text: s.batteryPowerEntity);
    _gridCtrl = TextEditingController(text: s.gridPowerEntity);
    _socCtrl = TextEditingController(text: s.batterySocEntity);
    _todayPvCtrl = TextEditingController(text: s.todayPvEnergyEntity);
    _todayLoadCtrl = TextEditingController(text: s.todayLoadEnergyEntity);
    _todayImportCtrl = TextEditingController(text: s.todayImportEnergyEntity);
    _todayExportCtrl = TextEditingController(text: s.todayExportEnergyEntity);
  }

  @override
  void dispose() {
    for (final c in [
      _urlCtrl, _tokenCtrl, _pvCtrl, _loadCtrl, _batteryCtrl, _gridCtrl,
      _socCtrl, _todayPvCtrl, _todayLoadCtrl, _todayImportCtrl, _todayExportCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  HASettings _buildSettings() => HASettings(
        baseUrl: _urlCtrl.text.trim(),
        accessToken: _tokenCtrl.text.trim(),
        pvPowerEntity: _pvCtrl.text.trim(),
        loadPowerEntity: _loadCtrl.text.trim(),
        batteryPowerEntity: _batteryCtrl.text.trim(),
        gridPowerEntity: _gridCtrl.text.trim(),
        batterySocEntity: _socCtrl.text.trim(),
        todayPvEnergyEntity: _todayPvCtrl.text.trim(),
        todayLoadEnergyEntity: _todayLoadCtrl.text.trim(),
        todayImportEnergyEntity: _todayImportCtrl.text.trim(),
        todayExportEnergyEntity: _todayExportCtrl.text.trim(),
      );

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final svc = HomeAssistantService(_buildSettings());
    final ok = await svc.testConnection();
    svc.dispose();
    setState(() {
      _testing = false;
      _testSuccess = ok;
      _testResult = ok
          ? 'Connected successfully!'
          : 'Could not connect. Check URL and token.';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<SettingsProvider>().save(_buildSettings());
    if (!mounted) return;
    if (widget.isFirstRun) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: widget.isFirstRun
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.isFirstRun) ...[
              const Icon(Icons.wb_sunny_rounded,
                  color: AppTheme.solar, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Connect to Home Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Enter your HA details to get started',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 28),
            ],
            _sectionHeader('Connection'),
            _field(
              controller: _urlCtrl,
              label: 'Home Assistant URL',
              hint: 'http://homeassistant.local:8123',
              icon: Icons.link,
              validator: (v) =>
                  v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            _field(
              controller: _tokenCtrl,
              label: 'Long-Lived Access Token',
              hint: 'Paste your HA token here',
              icon: Icons.key,
              obscure: _obscureToken,
              suffixIcon: IconButton(
                icon: Icon(_obscureToken
                    ? Icons.visibility_off
                    : Icons.visibility),
                onPressed: () =>
                    setState(() => _obscureToken = !_obscureToken),
                color: AppTheme.textSecondary,
              ),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            if (_testResult != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: (_testSuccess ? AppTheme.success : AppTheme.error)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _testSuccess ? AppTheme.success : AppTheme.error,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _testSuccess ? Icons.check_circle : Icons.error,
                      color: _testSuccess ? AppTheme.success : AppTheme.error,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_testResult!,
                          style: TextStyle(
                              color: _testSuccess
                                  ? AppTheme.success
                                  : AppTheme.error,
                              fontSize: 13)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _testing ? null : _testConnection,
              icon: _testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.wifi_tethering),
              label: const Text('Test Connection'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.solar,
                side: const BorderSide(color: AppTheme.solar),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 28),
            _sectionHeader('GivTCP Entity IDs'),
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Replace the defaults with your actual entity IDs from HA.\n'
                'Find them in Settings → Devices & Services → GivTCP.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),
            _field(
                controller: _pvCtrl,
                label: 'Solar PV Power',
                icon: Icons.wb_sunny,
                color: AppTheme.solar),
            const SizedBox(height: 12),
            _field(
                controller: _loadCtrl,
                label: 'House Load Power',
                icon: Icons.home,
                color: AppTheme.home),
            const SizedBox(height: 12),
            _field(
                controller: _batteryCtrl,
                label: 'Battery Power',
                icon: Icons.battery_charging_full,
                color: AppTheme.battery),
            const SizedBox(height: 12),
            _field(
                controller: _gridCtrl,
                label: 'Grid Power',
                icon: Icons.electric_bolt,
                color: AppTheme.grid),
            const SizedBox(height: 12),
            _field(
                controller: _socCtrl,
                label: 'Battery State of Charge (%)',
                icon: Icons.battery_full,
                color: AppTheme.battery),
            const SizedBox(height: 28),
            _sectionHeader('Today\'s Energy Totals'),
            _field(
                controller: _todayPvCtrl,
                label: 'Solar Generation Today (kWh)',
                icon: Icons.wb_sunny,
                color: AppTheme.solar),
            const SizedBox(height: 12),
            _field(
                controller: _todayLoadCtrl,
                label: 'Consumption Today (kWh)',
                icon: Icons.home,
                color: AppTheme.home),
            const SizedBox(height: 12),
            _field(
                controller: _todayImportCtrl,
                label: 'Grid Import Today (kWh)',
                icon: Icons.download,
                color: AppTheme.grid),
            const SizedBox(height: 12),
            _field(
                controller: _todayExportCtrl,
                label: 'Grid Export Today (kWh)',
                icon: Icons.upload,
                color: AppTheme.gridExport),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _save,
              child: const Text('Save & Connect'),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text(
          title,
          style: const TextStyle(
            color: AppTheme.solar,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      );

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    Color color = AppTheme.textSecondary,
    bool obscure = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: color, size: 20),
        suffixIcon: suffixIcon,
      ),
    );
  }
}
