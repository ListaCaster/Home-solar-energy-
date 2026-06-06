# Home Solar Energy Monitor

A Flutter mobile app (iOS + Android) that connects to your **Home Assistant** instance and displays live solar energy data from a **GivEnergy** inverter and battery — inspired by the official GivEnergy app.

## Features

| Feature | Details |
|---|---|
| **Live power flow diagram** | Animated Solar → Home → Battery / Grid flow with real-time watt values |
| **Battery state of charge** | Animated progress bar, charge/discharge direction and rate |
| **Today's energy totals** | Generated · Consumed · Imported · Exported (kWh) |
| **Self-sufficiency & self-consumption** | Calculated metrics with circular progress indicators |
| **Historical charts** | 7 / 14 / 30-day bar charts, toggle each series on/off |
| **Real-time WebSocket** | Pushes HA `state_changed` events so values update instantly |
| **Configurable entity IDs** | Every GivTCP sensor ID is editable in-app |

---

## Prerequisites

1. **Home Assistant** running on a Raspberry Pi (or anywhere on your network)
2. **GivTCP integration** installed in HA ([docs](https://github.com/britkat1980/giv_tcp))
3. A **Long-Lived Access Token** from HA:
   - Open HA → your profile → scroll to bottom → **Create Token**
4. **Flutter SDK** ≥ 3.19 installed on your development machine

---

## Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/listacaster/home-solar-energy-.git
cd home-solar-energy-

# 2. Generate platform directories (android/, ios/, etc.)
flutter create . --project-name home_solar_energy --org com.solar

# 3. Get dependencies
flutter pub get

# 4. Run on a connected device or emulator
flutter run
```

> **Note:** `flutter create .` on an existing project only creates missing platform files — it will not overwrite any `lib/` source code or `pubspec.yaml`.

---

## First-Run Setup (in the app)

1. Enter your **Home Assistant URL** — e.g. `http://homeassistant.local:8123`
2. Paste your **Long-Lived Access Token**
3. Tap **Test Connection** to verify
4. Update the **GivTCP entity IDs** to match your inverter's serial number

   Typical GivTCP entity pattern:
   ```
   sensor.givtcp_<SERIAL>_pv_power
   sensor.givtcp_<SERIAL>_load_power
   sensor.givtcp_<SERIAL>_battery_power
   sensor.givtcp_<SERIAL>_grid_power
   sensor.givtcp_<SERIAL>_soc
   sensor.givtcp_<SERIAL>_today_pv_generation
   sensor.givtcp_<SERIAL>_today_load_energy
   sensor.givtcp_<SERIAL>_import_energy_today_kwh
   sensor.givtcp_<SERIAL>_export_energy_today_kwh
   ```

   Find your exact entity IDs in HA under **Settings → Devices & Services → GivTCP**.

5. Tap **Save & Connect**

---

## Project Structure

```
lib/
├── main.dart                   # App entry, Provider wiring
├── app.dart                    # MaterialApp + dark theme
├── theme/app_theme.dart        # Colours, typography, component styles
├── models/
│   ├── energy_data.dart        # EnergyData + EnergyHistoryPoint
│   └── ha_settings.dart        # HA connection + entity ID config
├── services/
│   └── home_assistant_service.dart   # REST + WebSocket HA client
├── providers/
│   ├── settings_provider.dart  # Persists HASettings (SharedPreferences)
│   └── energy_provider.dart    # Live data state, WS lifecycle
└── screens/
│   ├── splash_screen.dart      # Boot screen → routes to dashboard or setup
│   ├── dashboard_screen.dart   # Main view: flow diagram + battery + stats
│   ├── history_screen.dart     # Bar charts for past N days
│   └── settings_screen.dart   # HA connection + entity ID configuration
└── widgets/
    ├── power_flow_diagram.dart  # Animated CustomPainter power flow
    ├── battery_widget.dart      # SOC progress bar + charge direction
    ├── today_stats_row.dart     # Four kWh stat cards
    └── history_chart.dart       # fl_chart BarChart with legend
```

---

## Dependencies

| Package | Purpose |
|---|---|
| `http` | REST API calls to Home Assistant |
| `web_socket_channel` | Real-time WebSocket for `state_changed` events |
| `fl_chart` | Historical energy bar charts |
| `provider` | State management |
| `shared_preferences` | Persist settings on device |
| `intl` | Date formatting |

---

## Android Network Note

The app sets `android:usesCleartextTraffic="true"` in `AndroidManifest.xml` so it can reach a plain `http://` Home Assistant. If your HA is served over HTTPS (e.g. via Nabu Casa or a reverse proxy) you can set this to `false`.

## iOS Network Note

`NSAllowsLocalNetworking` and `NSBonjourServices` in `Info.plist` allow the app to reach `homeassistant.local` on iOS 14+. No changes needed for HTTPS.
