class EnergyData {
  final double pvPowerW;
  final double loadPowerW;
  final double batteryPowerW; // positive = charging, negative = discharging
  final double gridPowerW; // positive = importing, negative = exporting
  final double batterySoc; // 0–100 %
  final double todayPvKwh;
  final double todayLoadKwh;
  final double todayImportKwh;
  final double todayExportKwh;
  final DateTime lastUpdated;
  final bool isConnected;
  final String? error;

  EnergyData({
    this.pvPowerW = 0,
    this.loadPowerW = 0,
    this.batteryPowerW = 0,
    this.gridPowerW = 0,
    this.batterySoc = 0,
    this.todayPvKwh = 0,
    this.todayLoadKwh = 0,
    this.todayImportKwh = 0,
    this.todayExportKwh = 0,
    DateTime? lastUpdated,
    this.isConnected = false,
    this.error,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  factory EnergyData.empty() => EnergyData(isConnected: false);

  bool get isBatteryCharging => batteryPowerW > 20;
  bool get isBatteryDischarging => batteryPowerW < -20;
  bool get isExportingToGrid => gridPowerW < -20;
  bool get isImportingFromGrid => gridPowerW > 20;
  bool get hasSolar => pvPowerW > 50;

  double get solarToHomePower {
    if (!hasSolar) return 0;
    final directSolar = pvPowerW - (isBatteryCharging ? batteryPowerW : 0);
    return directSolar.clamp(0, loadPowerW);
  }

  double get batteryColor => batterySoc > 50
      ? 0
      : batterySoc > 20
          ? 1
          : 2; // 0=green,1=amber,2=red

  EnergyData copyWith({
    double? pvPowerW,
    double? loadPowerW,
    double? batteryPowerW,
    double? gridPowerW,
    double? batterySoc,
    double? todayPvKwh,
    double? todayLoadKwh,
    double? todayImportKwh,
    double? todayExportKwh,
    DateTime? lastUpdated,
    bool? isConnected,
    String? error,
  }) {
    return EnergyData(
      pvPowerW: pvPowerW ?? this.pvPowerW,
      loadPowerW: loadPowerW ?? this.loadPowerW,
      batteryPowerW: batteryPowerW ?? this.batteryPowerW,
      gridPowerW: gridPowerW ?? this.gridPowerW,
      batterySoc: batterySoc ?? this.batterySoc,
      todayPvKwh: todayPvKwh ?? this.todayPvKwh,
      todayLoadKwh: todayLoadKwh ?? this.todayLoadKwh,
      todayImportKwh: todayImportKwh ?? this.todayImportKwh,
      todayExportKwh: todayExportKwh ?? this.todayExportKwh,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isConnected: isConnected ?? this.isConnected,
      error: error,
    );
  }
}

class EnergyHistoryPoint {
  final DateTime date;
  final double pvKwh;
  final double loadKwh;
  final double importKwh;
  final double exportKwh;

  const EnergyHistoryPoint({
    required this.date,
    required this.pvKwh,
    required this.loadKwh,
    required this.importKwh,
    required this.exportKwh,
  });
}
