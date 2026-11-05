import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/app_exception.dart';
import '../../../domain/models/profile.dart';
import '../../../utils/result.dart';

/// The signed-in user's profile, shared by Perfil and the Dashboard greeting.
class ProfileViewModel extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() async {
    // Reload for whoever signs in next; nobody signed in has no profile
    final username = ref.watch(
      sessionProvider.select((session) => session.value?.username),
    );
    if (username == null) throw const UnauthorizedException();

    return switch (await ref.read(meRepositoryProvider).getProfile()) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };
  }

  /// Saves the editable fields. The profile on screen only changes once the
  /// server has accepted them, so a refused email is not shown as saved.
  Future<Result<Profile>> save({
    required String name,
    required String email,
    required String phone,
  }) async {
    final result = await ref
        .read(meRepositoryProvider)
        .updateProfile(
          name: name.trim(),
          email: email.trim(),
          phone: phone.trim(),
        );
    if (result case Ok(:final value)) state = AsyncData(value);
    return result;
  }

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final profileProvider = AsyncNotifierProvider<ProfileViewModel, Profile>(
  ProfileViewModel.new,
);
