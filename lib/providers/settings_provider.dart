import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ha_settings.dart';

class SettingsProvider extends ChangeNotifier {
  HASettings _settings = const HASettings();
  static const _key = 'ha_settings_v1';

  HASettings get settings => _settings;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json != null) {
      try {
        _settings = HASettings.fromJson(
            jsonDecode(json) as Map<String, dynamic>);
      } catch (_) {
        _settings = const HASettings();
      }
    }
  }

  Future<void> save(HASettings updated) async {
    _settings = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(updated.toJson()));
    notifyListeners();
  }
}
