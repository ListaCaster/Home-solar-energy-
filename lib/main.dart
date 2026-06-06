import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/energy_provider.dart';
import 'providers/settings_provider.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsProvider = SettingsProvider();
  await settingsProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProxyProvider<SettingsProvider, EnergyProvider>(
          create: (ctx) => EnergyProvider(
            ctx.read<SettingsProvider>(),
          ),
          update: (_, settings, energy) {
            energy?.updateSettings(settings);
            return energy ?? EnergyProvider(settings);
          },
        ),
      ],
      child: const SolarEnergyApp(),
    ),
  );
}
