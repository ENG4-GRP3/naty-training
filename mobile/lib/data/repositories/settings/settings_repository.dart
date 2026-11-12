import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../domain/models/theme_preference.dart';

/// Preferences of this device, kept apart from the account: the API has
/// nowhere to store them.
abstract interface class SettingsRepository {
  ThemePreference get themePreference;

  Future<void> saveThemePreference(ThemePreference preference);
}

/// Keeps the preferences in the same storage as the session, so the app
/// needs no other plugin. Call [restore] before anything reads them.
class SettingsRepositoryLocal implements SettingsRepository {
  SettingsRepositoryLocal({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  static const _themeKey = 'theme';

  final FlutterSecureStorage _storage;
  ThemePreference _themePreference = ThemePreference.system;

  @override
  ThemePreference get themePreference => _themePreference;

  /// Loads what the last launch saved. Anything unreadable falls back to
  /// following the device.
  Future<void> restore() async {
    try {
      final raw = await _storage.read(key: _themeKey);
      _themePreference =
          ThemePreference.values.asNameMap()[raw] ?? ThemePreference.system;
    } on Object catch (error) {
      debugPrint('[settings] could not read the theme: $error');
    }
  }

  @override
  Future<void> saveThemePreference(ThemePreference preference) async {
    _themePreference = preference;
    // The choice already applies; a storage failure only loses it on restart
    try {
      await _storage.write(key: _themeKey, value: preference.name);
    } on Object catch (error) {
      debugPrint('[settings] could not save the theme: $error');
    }
  }
}

/// For tests: starts on [themePreference] and forgets everything.
class SettingsRepositoryMemory implements SettingsRepository {
  SettingsRepositoryMemory({this.themePreference = ThemePreference.light});

  @override
  ThemePreference themePreference;

  @override
  Future<void> saveThemePreference(ThemePreference preference) async {
    themePreference = preference;
  }
}
