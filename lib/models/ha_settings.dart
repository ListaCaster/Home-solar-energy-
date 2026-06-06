class HASettings {
  final String baseUrl;
  final String accessToken;
  final String pvPowerEntity;
  final String loadPowerEntity;
  final String batteryPowerEntity;
  final String gridPowerEntity;
  final String batterySocEntity;
  final String todayPvEnergyEntity;
  final String todayLoadEnergyEntity;
  final String todayImportEnergyEntity;
  final String todayExportEnergyEntity;

  const HASettings({
    this.baseUrl = 'http://homeassistant.local:8123',
    this.accessToken = '',
    this.pvPowerEntity = 'sensor.givtcp_pv_power',
    this.loadPowerEntity = 'sensor.givtcp_load_power',
    this.batteryPowerEntity = 'sensor.givtcp_battery_power',
    this.gridPowerEntity = 'sensor.givtcp_grid_power',
    this.batterySocEntity = 'sensor.givtcp_soc',
    this.todayPvEnergyEntity = 'sensor.givtcp_today_pv_generation',
    this.todayLoadEnergyEntity = 'sensor.givtcp_today_load_energy',
    this.todayImportEnergyEntity = 'sensor.givtcp_import_energy_today_kwh',
    this.todayExportEnergyEntity = 'sensor.givtcp_export_energy_today_kwh',
  });

  bool get isConfigured => accessToken.isNotEmpty && baseUrl.isNotEmpty;

  String get wsUrl {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 8123);
    return '$scheme://${uri.host}:$port/api/websocket';
  }

  List<String> get allPowerEntities => [
        pvPowerEntity,
        loadPowerEntity,
        batteryPowerEntity,
        gridPowerEntity,
        batterySocEntity,
      ];

  List<String> get allTodayEntities => [
        todayPvEnergyEntity,
        todayLoadEnergyEntity,
        todayImportEnergyEntity,
        todayExportEnergyEntity,
      ];

  HASettings copyWith({
    String? baseUrl,
    String? accessToken,
    String? pvPowerEntity,
    String? loadPowerEntity,
    String? batteryPowerEntity,
    String? gridPowerEntity,
    String? batterySocEntity,
    String? todayPvEnergyEntity,
    String? todayLoadEnergyEntity,
    String? todayImportEnergyEntity,
    String? todayExportEnergyEntity,
  }) {
    return HASettings(
      baseUrl: baseUrl ?? this.baseUrl,
      accessToken: accessToken ?? this.accessToken,
      pvPowerEntity: pvPowerEntity ?? this.pvPowerEntity,
      loadPowerEntity: loadPowerEntity ?? this.loadPowerEntity,
      batteryPowerEntity: batteryPowerEntity ?? this.batteryPowerEntity,
      gridPowerEntity: gridPowerEntity ?? this.gridPowerEntity,
      batterySocEntity: batterySocEntity ?? this.batterySocEntity,
      todayPvEnergyEntity: todayPvEnergyEntity ?? this.todayPvEnergyEntity,
      todayLoadEnergyEntity: todayLoadEnergyEntity ?? this.todayLoadEnergyEntity,
      todayImportEnergyEntity:
          todayImportEnergyEntity ?? this.todayImportEnergyEntity,
      todayExportEnergyEntity:
          todayExportEnergyEntity ?? this.todayExportEnergyEntity,
    );
  }

  Map<String, dynamic> toJson() => {
        'baseUrl': baseUrl,
        'accessToken': accessToken,
        'pvPowerEntity': pvPowerEntity,
        'loadPowerEntity': loadPowerEntity,
        'batteryPowerEntity': batteryPowerEntity,
        'gridPowerEntity': gridPowerEntity,
        'batterySocEntity': batterySocEntity,
        'todayPvEnergyEntity': todayPvEnergyEntity,
        'todayLoadEnergyEntity': todayLoadEnergyEntity,
        'todayImportEnergyEntity': todayImportEnergyEntity,
        'todayExportEnergyEntity': todayExportEnergyEntity,
      };

  factory HASettings.fromJson(Map<String, dynamic> json) => HASettings(
        baseUrl: json['baseUrl'] as String? ?? 'http://homeassistant.local:8123',
        accessToken: json['accessToken'] as String? ?? '',
        pvPowerEntity:
            json['pvPowerEntity'] as String? ?? 'sensor.givtcp_pv_power',
        loadPowerEntity:
            json['loadPowerEntity'] as String? ?? 'sensor.givtcp_load_power',
        batteryPowerEntity: json['batteryPowerEntity'] as String? ??
            'sensor.givtcp_battery_power',
        gridPowerEntity:
            json['gridPowerEntity'] as String? ?? 'sensor.givtcp_grid_power',
        batterySocEntity:
            json['batterySocEntity'] as String? ?? 'sensor.givtcp_soc',
        todayPvEnergyEntity: json['todayPvEnergyEntity'] as String? ??
            'sensor.givtcp_today_pv_generation',
        todayLoadEnergyEntity: json['todayLoadEnergyEntity'] as String? ??
            'sensor.givtcp_today_load_energy',
        todayImportEnergyEntity: json['todayImportEnergyEntity'] as String? ??
            'sensor.givtcp_import_energy_today_kwh',
        todayExportEnergyEntity: json['todayExportEnergyEntity'] as String? ??
            'sensor.givtcp_export_energy_today_kwh',
      );
}
