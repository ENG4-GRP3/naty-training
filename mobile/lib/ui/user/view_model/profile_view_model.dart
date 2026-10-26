import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';

/// Comando da aba Perfil.
class ProfileViewModel extends Notifier<void> {
  @override
  void build() {}

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final profileViewModelProvider = NotifierProvider<ProfileViewModel, void>(
  ProfileViewModel.new,
);
