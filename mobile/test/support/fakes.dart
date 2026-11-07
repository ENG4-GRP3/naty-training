import 'dart:async';

import 'package:training/data/repositories/auth/auth_repository.dart';
import 'package:training/data/repositories/me/me_repository.dart';
import 'package:training/data/repositories/system/backend_status_repository.dart';
import 'package:training/data/repositories/task/task_repository.dart';
import 'package:training/data/repositories/task/task_repository_mock.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/profile.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';

/// Profile endpoints over an in-memory profile. The current password is
/// [currentPassword]; anything else is refused the way the server does.
class FakeMeRepository implements MeRepository {
  FakeMeRepository({Profile? profile})
    : profile =
          profile ??
          const Profile(
            id: 'person-1',
            username: 'naty',
            name: 'naty',
            role: UserRole.admin,
          );

  Profile profile;
  String currentPassword = 'senhaAtual1';

  /// When set, saving the profile fails with this instead.
  AppException? failure;

  final List<String> newPasswords = [];

  @override
  Future<Result<Profile>> getProfile() async => Result.ok(profile);

  @override
  Future<Result<Profile>> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    if (failure != null) return Result.error(failure!);
    profile = profile.copyWith(
      name: name,
      email: email.isEmpty ? null : email,
      phone: phone.isEmpty ? null : phone,
    );
    return Result.ok(profile);
  }

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword != this.currentPassword) {
      return const Result.error(
        ApiException('Senha atual incorreta', statusCode: 400),
      );
    }
    this.currentPassword = newPassword;
    newPasswords.add(newPassword);
    return const Result.ok(null);
  }
}

/// A signed-in session for [username] holding [role].
Session sessionFor(String username, {UserRole role = UserRole.admin}) =>
    Session(
      username: username,
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
      roles: {role},
    );

/// [TaskRepository] over the seeded board whose writes the test controls:
/// hold them with [gate], fail them with [failure], and inspect [writes].
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({List<Task>? seed})
    : _store = TaskRepositoryMock(latency: Duration.zero, seed: seed);

  final TaskRepositoryMock _store;

  /// Completed by the test to let pending writes through.
  Completer<void>? gate;

  /// When set, every write fails with this instead.
  AppException? failure;

  /// Tasks as each write sent them, in the order they reached the "server".
  final List<Task> writes = [];

  int loadCount = 0;

  @override
  Future<Result<List<Task>>> getTasks() {
    loadCount++;
    return _store.getTasks();
  }

  Future<Result<T>> _write<T>(
    Task? sent,
    Future<Result<T>> Function() apply,
  ) async {
    if (gate != null) await gate!.future;
    if (sent != null) writes.add(sent);
    if (failure != null) return Result.error(failure!);
    return apply();
  }

  @override
  Future<Result<Task>> create(TaskDraft draft) =>
      _write(null, () => _store.create(draft));

  @override
  Future<Result<Task>> update(Task task) =>
      _write(task, () => _store.update(task));

  @override
  Future<Result<Task>> setStatus(
    Task task,
    TaskStatus status, {
    DateTime? completeAt,
  }) {
    final sent = task.copyWith(
      status: status,
      completeAt: completeAt ?? task.completeAt,
    );
    return _write(sent, () => _store.update(sent));
  }

  @override
  Future<Result<Task>> toggleStep(Task task, int index) {
    final sent = task.withStepToggled(index);
    return _write(sent, () => _store.update(sent));
  }

  @override
  Future<Result<void>> delete(String id) =>
      _write(null, () => _store.delete(id));
}

/// Canned [BackendStatusRepository] whose answer each test decides up front.
class FakeBackendStatusRepository implements BackendStatusRepository {
  FakeBackendStatusRepository(this.response);

  Result<String> response;
  int pingCount = 0;

  /// Completed by the test to control when [ping] returns.
  Completer<void>? gate;

  @override
  Future<Result<String>> ping() async {
    pingCount++;
    if (gate != null) await gate!.future;
    return response;
  }
}

/// Accepts any username with the password `correct`.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({Session? session}) : _session = session;

  final _controller = StreamController<Session?>.broadcast();
  Session? _session;

  int signInCount = 0;
  int googleSignInCount = 0;
  final List<String?> googleIdTokens = [];
  bool googleSignInConfigured = true;

  /// Completed by the test to control when [signIn] returns.
  Completer<void>? gate;
  Completer<void>? googleGate;

  /// When set, every sign-in fails with this instead.
  AppException? failure;
  bool cancelGoogleSignIn = false;

  @override
  Session? get currentSession => _session;

  @override
  bool get isAuthenticated => _session != null;

  @override
  Stream<Session?> get sessionChanges => _controller.stream;

  @override
  bool get isGoogleSignInConfigured => googleSignInConfigured;

  @override
  Future<void> initializeGoogleSignIn() async {}

  @override
  Stream<String> get googleSignInWebIdTokens => const Stream.empty();

  @override
  Future<Result<Session>> signIn({
    required String username,
    required String password,
  }) async {
    signInCount++;
    if (gate != null) await gate!.future;
    if (failure != null) return Result.error(failure!);
    if (password != 'correct') {
      return const Result.error(UnauthorizedException());
    }
    final session = Session(
      username: username,
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    _session = session;
    _controller.add(session);
    return Result.ok(session);
  }

  @override
  Future<Result<Session?>> signInWithGoogle({String? idToken}) async {
    googleSignInCount++;
    googleIdTokens.add(idToken);
    if (googleGate != null) await googleGate!.future;
    if (failure != null) return Result.error(failure!);
    if (cancelGoogleSignIn) return const Result.ok(null);

    final session = Session(
      username: 'google@example.com',
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    _session = session;
    _controller.add(session);
    return Result.ok(session);
  }

  @override
  Future<Session?> refresh(String refreshToken) async => _session;

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
