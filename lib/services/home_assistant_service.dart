import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/energy_data.dart';
import '../models/ha_settings.dart';

typedef StateUpdateCallback = void Function(String entityId, double value);

class HomeAssistantService {
  HASettings settings;

  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;
  int _msgId = 1;
  bool _authenticated = false;

  StateUpdateCallback? onStateUpdate;
  VoidCallback? onConnected;
  void Function(String)? onError;

  HomeAssistantService(this.settings);

  // ─── REST: fetch all current entity states ───────────────────────────────

  Future<EnergyData> fetchCurrentData() async {
    final entities = [
      ...settings.allPowerEntities,
      ...settings.allTodayEntities,
    ];

    final values = <String, double>{};
    await Future.wait(entities.map((id) => _fetchState(id).then((v) {
          values[id] = v;
        })));

    return EnergyData(
      pvPowerW: values[settings.pvPowerEntity] ?? 0,
      loadPowerW: values[settings.loadPowerEntity] ?? 0,
      batteryPowerW: values[settings.batteryPowerEntity] ?? 0,
      gridPowerW: values[settings.gridPowerEntity] ?? 0,
      batterySoc: values[settings.batterySocEntity] ?? 0,
      todayPvKwh: values[settings.todayPvEnergyEntity] ?? 0,
      todayLoadKwh: values[settings.todayLoadEnergyEntity] ?? 0,
      todayImportKwh: values[settings.todayImportEnergyEntity] ?? 0,
      todayExportKwh: values[settings.todayExportEnergyEntity] ?? 0,
      lastUpdated: DateTime.now(),
      isConnected: true,
    );
  }

  Future<double> _fetchState(String entityId) async {
    final uri = Uri.parse('${settings.baseUrl}/api/states/$entityId');
    final response = await http.get(uri, headers: _headers).timeout(
          const Duration(seconds: 10),
        );
    if (response.statusCode != 200) return 0;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return _parse(data['state'] as String?);
  }

  // ─── REST: history ────────────────────────────────────────────────────────

  Future<List<EnergyHistoryPoint>> fetchHistory(int days) async {
    final end = DateTime.now();
    final start = end.subtract(Duration(days: days));
    final startIso = start.toUtc().toIso8601String();
    final endIso = end.toUtc().toIso8601String();

    final entities = settings.allTodayEntities.join(',');
    final uri = Uri.parse(
      '${settings.baseUrl}/api/history/period/$startIso'
      '?filter_entity_id=$entities&end_time=$endIso'
      '&minimal_response=true&significant_changes_only=false',
    );

    final response = await http.get(uri, headers: _headers).timeout(
          const Duration(seconds: 20),
        );
    if (response.statusCode != 200) return [];

    final raw = jsonDecode(response.body) as List<dynamic>;

    // Build map: entityId -> list of (timestamp, value)
    final entityHistory = <String, Map<String, double>>{};
    for (final entityList in raw) {
      final list = entityList as List<dynamic>;
      if (list.isEmpty) continue;
      final entityId =
          ((list.first as Map<String, dynamic>)['entity_id'] as String?) ?? '';
      final byDay = <String, double>{};
      for (final entry in list) {
        final e = entry as Map<String, dynamic>;
        final ts = DateTime.tryParse(e['last_changed'] as String? ?? '');
        if (ts == null) continue;
        final dayKey = '${ts.year}-${ts.month}-${ts.day}';
        final val = _parse(e['state'] as String?);
        // Keep the maximum value per day (= end-of-day total for accumulating sensors)
        if (!byDay.containsKey(dayKey) || val > byDay[dayKey]!) {
          byDay[dayKey] = val;
        }
      }
      entityHistory[entityId] = byDay;
    }

    // Build history points for each day
    final points = <EnergyHistoryPoint>[];
    for (int i = days - 1; i >= 0; i--) {
      final date = end.subtract(Duration(days: i));
      final key = '${date.year}-${date.month}-${date.day}';
      points.add(EnergyHistoryPoint(
        date: DateTime(date.year, date.month, date.day),
        pvKwh: entityHistory[settings.todayPvEnergyEntity]?[key] ?? 0,
        loadKwh: entityHistory[settings.todayLoadEnergyEntity]?[key] ?? 0,
        importKwh: entityHistory[settings.todayImportEnergyEntity]?[key] ?? 0,
        exportKwh: entityHistory[settings.todayExportEnergyEntity]?[key] ?? 0,
      ));
    }
    return points;
  }

  // ─── WebSocket: real-time updates ────────────────────────────────────────

  Future<void> connectWebSocket() async {
    await disconnectWebSocket();
    _authenticated = false;
    _msgId = 1;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(settings.wsUrl));
      _wsSub = _channel!.stream.listen(
        _onWsMessage,
        onError: (e) => onError?.call(e.toString()),
        onDone: () => onError?.call('WebSocket disconnected'),
      );
    } catch (e) {
      onError?.call(e.toString());
    }
  }

  void _onWsMessage(dynamic raw) {
    final msg = jsonDecode(raw as String) as Map<String, dynamic>;
    final type = msg['type'] as String?;

    switch (type) {
      case 'auth_required':
        _send({'type': 'auth', 'access_token': settings.accessToken});
      case 'auth_ok':
        _authenticated = true;
        _subscribeToStateChanges();
        onConnected?.call();
      case 'auth_invalid':
        onError?.call('Invalid access token');
      case 'event':
        if (_authenticated) _handleStateEvent(msg);
    }
  }

  void _subscribeToStateChanges() {
    _send({
      'id': _msgId++,
      'type': 'subscribe_events',
      'event_type': 'state_changed',
    });
  }

  void _handleStateEvent(Map<String, dynamic> msg) {
    final event = msg['event'] as Map<String, dynamic>?;
    final data = event?['data'] as Map<String, dynamic>?;
    final entityId = data?['entity_id'] as String?;
    final newState = data?['new_state'] as Map<String, dynamic>?;
    final stateStr = newState?['state'] as String?;

    if (entityId == null || stateStr == null) return;

    final allEntities = {
      ...settings.allPowerEntities,
      ...settings.allTodayEntities,
    };
    if (!allEntities.contains(entityId)) return;

    final value = _parse(stateStr);
    onStateUpdate?.call(entityId, value);
  }

  Future<void> disconnectWebSocket() async {
    await _wsSub?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _wsSub = null;
    _authenticated = false;
  }

  // ─── Connection test ──────────────────────────────────────────────────────

  Future<bool> testConnection() async {
    try {
      final uri = Uri.parse('${settings.baseUrl}/api/');
      final response =
          await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${settings.accessToken}',
        'Content-Type': 'application/json',
      };

  void _send(Map<String, dynamic> msg) {
    _channel?.sink.add(jsonEncode(msg));
  }

  double _parse(String? state) {
    if (state == null || state == 'unavailable' || state == 'unknown') return 0;
    return double.tryParse(state) ?? 0;
  }

  void dispose() {
    disconnectWebSocket();
  }
}

typedef VoidCallback = void Function();
