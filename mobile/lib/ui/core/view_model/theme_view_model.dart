import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/theme_preference.dart';

/// The look picked in Perfil, applied at once and kept for the next launch.
class ThemeViewModel extends Notifier<ThemePreference> {
  @override
  ThemePreference build() =>
      ref.watch(settingsRepositoryProvider).themePreference;

  Future<void> select(ThemePreference preference) async {
    state = preference;
    await ref.read(settingsRepositoryProvider).saveThemePreference(preference);
  }
}

final themePreferenceProvider =
    NotifierProvider<ThemeViewModel, ThemePreference>(ThemeViewModel.new);
