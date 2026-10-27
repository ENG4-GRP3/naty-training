import '../../../domain/models/app_exception.dart';
import '../../../domain/models/profile.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/me_api_service.dart';
import '../../services/api/model/me_dtos.dart';
import '../../services/session_store.dart';

/// The signed-in user's profile and password.
abstract interface class MeRepository {
  Future<Result<Profile>> getProfile();

  /// Saves name, email and phone; an empty email or phone clears it.
  Future<Result<Profile>> updateProfile({
    required String name,
    required String email,
    required String phone,
  });

  /// Fails with an [ApiException] carrying the server's reason (e.g. "Senha
  /// atual incorreta") when the change is refused.
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

class MeRepositoryRemote implements MeRepository {
  MeRepositoryRemote({required MeApiService api}) : _api = api;

  final MeApiService _api;

  @override
  Future<Result<Profile>> getProfile() =>
      guardApiCall(() async => (await _api.getMe()).toDomain());

  @override
  Future<Result<Profile>> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) => guardApiCall(() async {
    final saved = await _api.updateMe(
      UpdateMeDto(name: name, email: email, phone: phone),
    );
    return saved.toDomain();
  });

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => guardApiCall(
    () => _api.changePassword(
      ChangePasswordDto(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    ),
  );
}

/// For `USE_MOCKS=true`: a profile named after whoever signed in, kept in
/// memory. Any current password is accepted.
class MeRepositoryMock implements MeRepository {
  MeRepositoryMock({
    required SessionStore sessionStore,
    this.latency = const Duration(milliseconds: 400),
  }) : _sessionStore = sessionStore;

  final SessionStore _sessionStore;
  final Duration latency;
  Profile? _edited;

  @override
  Future<Result<Profile>> getProfile() async {
    await Future<void>.delayed(latency);
    final session = _sessionStore.session;
    if (session == null) return const Result.error(UnauthorizedException());
    final edited = _edited;
    if (edited != null && edited.username == session.username) {
      return Result.ok(edited);
    }
    return Result.ok(
      Profile(
        id: 'mock-profile',
        username: session.username,
        name: session.username,
        role: session.roles.isEmpty ? UserRole.admin : session.effectiveRole,
      ),
    );
  }

  @override
  Future<Result<Profile>> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final current = await getProfile();
    if (current case Ok(:final value)) {
      final saved = value.copyWith(
        name: name,
        email: email.isEmpty ? null : email,
        phone: phone.isEmpty ? null : phone,
      );
      _edited = saved;
      return Result.ok(saved);
    }
    return current;
  }

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future<void>.delayed(latency);
    return const Result.ok(null);
  }
}
