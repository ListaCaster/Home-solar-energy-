import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/energy_data.dart';
import '../services/home_assistant_service.dart';
import 'settings_provider.dart';

enum ConnectionStatus { disconnected, connecting, connected, error }

class EnergyProvider extends ChangeNotifier {
  EnergyData _data = EnergyData.empty();
  List<EnergyHistoryPoint> _history = [];
  ConnectionStatus _status = ConnectionStatus.disconnected;
  bool _historyLoading = false;
  String? _errorMessage;

  HomeAssistantService? _service;
  Timer? _pollTimer;
  SettingsProvider _settingsProvider;

  EnergyProvider(this._settingsProvider) {
    if (_settingsProvider.settings.isConfigured) {
      _initService();
    }
  }

  EnergyData get data => _data;
  List<EnergyHistoryPoint> get history => _history;
  ConnectionStatus get status => _status;
  bool get historyLoading => _historyLoading;
  String? get errorMessage => _errorMessage;
  bool get isConnected => _status == ConnectionStatus.connected;

  void updateSettings(SettingsProvider sp) {
    _settingsProvider = sp;
    _initService();
  }

  void _initService() {
    _pollTimer?.cancel();
    _service?.dispose();

    final s = _settingsProvider.settings;
    if (!s.isConfigured) {
      _status = ConnectionStatus.disconnected;
      notifyListeners();
      return;
    }

    _service = HomeAssistantService(s)
      ..onStateUpdate = _handleStateUpdate
      ..onConnected = _onWsConnected
      ..onError = _onWsError;

    _connect();
  }

  Future<void> _connect() async {
    _status = ConnectionStatus.connecting;
    _errorMessage = null;
    notifyListeners();

    try {
      _data = await _service!.fetchCurrentData();
      _status = ConnectionStatus.connected;
      notifyListeners();

      await _service!.connectWebSocket();

      // Fallback polling every 30s to keep today totals fresh
      _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
        try {
          final fresh = await _service!.fetchCurrentData();
          _data = fresh;
          notifyListeners();
        } catch (_) {}
      });
    } catch (e) {
      _status = ConnectionStatus.error;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void _onWsConnected() {
    _status = ConnectionStatus.connected;
    notifyListeners();
  }

  void _onWsError(String msg) {
    _status = ConnectionStatus.error;
    _errorMessage = msg;
    notifyListeners();
  }

  void _handleStateUpdate(String entityId, double value) {
    final s = _settingsProvider.settings;
    if (entityId == s.pvPowerEntity) {
      _data = _data.copyWith(pvPowerW: value, lastUpdated: DateTime.now(), isConnected: true);
    } else if (entityId == s.loadPowerEntity) {
      _data = _data.copyWith(loadPowerW: value, lastUpdated: DateTime.now());
    } else if (entityId == s.batteryPowerEntity) {
      _data = _data.copyWith(batteryPowerW: value, lastUpdated: DateTime.now());
    } else if (entityId == s.gridPowerEntity) {
      _data = _data.copyWith(gridPowerW: value, lastUpdated: DateTime.now());
    } else if (entityId == s.batterySocEntity) {
      _data = _data.copyWith(batterySoc: value, lastUpdated: DateTime.now());
    } else if (entityId == s.todayPvEnergyEntity) {
      _data = _data.copyWith(todayPvKwh: value);
    } else if (entityId == s.todayLoadEnergyEntity) {
      _data = _data.copyWith(todayLoadKwh: value);
    } else if (entityId == s.todayImportEnergyEntity) {
      _data = _data.copyWith(todayImportKwh: value);
    } else if (entityId == s.todayExportEnergyEntity) {
      _data = _data.copyWith(todayExportKwh: value);
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_service == null) return;
    try {
      _data = await _service!.fetchCurrentData();
      _status = ConnectionStatus.connected;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _status = ConnectionStatus.error;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> fetchHistory(int days) async {
    if (_service == null) return;
    _historyLoading = true;
    notifyListeners();
    try {
      _history = await _service!.fetchHistory(days);
    } catch (_) {
      _history = [];
    } finally {
      _historyLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _service?.dispose();
    super.dispose();
  }
}
