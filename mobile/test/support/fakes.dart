import 'dart:async';
import 'dart:typed_data';

import 'package:training/data/repositories/assignment/assignment_repository.dart';
import 'package:training/data/repositories/assignment/assignment_repository_mock.dart';
import 'package:training/data/repositories/auth/auth_repository.dart';
import 'package:training/data/repositories/department/department_repository.dart';
import 'package:training/data/repositories/department/department_repository_mock.dart';
import 'package:training/data/repositories/history/history_repository.dart';
import 'package:training/data/repositories/history/history_repository_mock.dart';
import 'package:training/data/repositories/person/person_repository.dart';
import 'package:training/data/repositories/person/person_repository_mock.dart';
import 'package:training/data/repositories/me/me_repository.dart';
import 'package:training/data/repositories/system/backend_status_repository.dart';
import 'package:training/data/repositories/task/task_repository.dart';
import 'package:training/data/repositories/task/task_repository_mock.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/audit_event.dart';
import 'package:training/domain/models/lookups.dart';
import 'package:training/domain/models/profile.dart';
import 'package:training/domain/models/quiz.dart';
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

  /// Every write by name (`update`, `assign`, `saveQuiz`…), in order.
  final List<String> requests = [];

  /// The last draft [create] received.
  TaskDraft? created;

  /// When set, only writes named this fail with [failure].
  String? failOnly;

  int loadCount = 0;

  @override
  Future<Result<List<Task>>> getTasks() {
    loadCount++;
    return _store.getTasks();
  }

  Future<Result<T>> _write<T>(
    String name,
    Task? sent,
    Future<Result<T>> Function() apply,
  ) async {
    if (gate != null) await gate!.future;
    requests.add(name);
    if (sent != null) writes.add(sent);
    if (failure != null && (failOnly == null || failOnly == name)) {
      return Result.error(failure!);
    }
    return apply();
  }

  @override
  Future<Result<Task>> create(TaskDraft draft) {
    created = draft;
    return _write('create', null, () => _store.create(draft));
  }

  @override
  Future<Result<Task>> update(Task task) =>
      _write('update', task, () => _store.update(task));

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
    return _write('setStatus', sent, () => _store.update(sent));
  }

  @override
  Future<Result<Task>> toggleStep(Task task, int index) {
    final sent = task.withStepToggled(index);
    return _write('toggleStep', sent, () => _store.update(sent));
  }

  @override
  Future<Result<void>> delete(String id) =>
      _write('delete', null, () => _store.delete(id));

  @override
  Future<Result<AuthoredQuiz>> getQuiz(String taskId) => _store.getQuiz(taskId);

  @override
  Future<Result<Task>> saveQuiz(Task task, QuizDraft quiz) =>
      _write('saveQuiz', null, () => _store.saveQuiz(task, quiz));

  @override
  Future<Result<Task>> assign(String taskId, TaskAssignee? assignee) =>
      _write('assign', null, () => _store.assign(taskId, assignee));

  @override
  Future<Result<List<AssigneeProgress>>> getProgress(String taskId) =>
      _store.getProgress(taskId);
}

/// [AssignmentRepository] over the seeded assignments, counting loads and
/// recording what each attempt sent.
class FakeAssignmentRepository implements AssignmentRepository {
  FakeAssignmentRepository({List<MockAssignment>? seed})
    : _store = AssignmentRepositoryMock(latency: Duration.zero, seed: seed);

  final AssignmentRepositoryMock _store;

  /// When set, every submission fails with this instead.
  AppException? failure;

  /// Completed by the test to let a pending submission through.
  Completer<void>? gate;

  /// The answers of each submission, in order.
  final List<Map<String, String>> submissions = [];

  int loadCount = 0;

  @override
  Future<Result<List<MyAssignment>>> getMine() {
    loadCount++;
    return _store.getMine();
  }

  @override
  Future<Result<Quiz>> getQuiz(String assignmentId) =>
      _store.getQuiz(assignmentId);

  @override
  Future<Result<QuizResult>> submit(
    String assignmentId,
    Map<String, String> answers,
  ) async {
    if (gate != null) await gate!.future;
    submissions.add(answers);
    if (failure != null) return Result.error(failure!);
    return _store.submit(assignmentId, answers);
  }
}

/// [PersonRepository] over the [mockPeople] whose writes the test controls:
/// hold them with [gate], fail them with [failure], and inspect [drafts].
class FakePersonRepository implements PersonRepository {
  FakePersonRepository({List<Person>? seed})
    : _store = PersonRepositoryMock(latency: Duration.zero, seed: seed);

  final PersonRepositoryMock _store;

  Completer<void>? gate;
  AppException? failure;

  /// Every draft saved, with the id it was saved over (null for a new one).
  final List<({String? id, PersonDraft draft})> drafts = [];
  final List<String> deleted = [];
  int loadCount = 0;

  @override
  Future<Result<List<Person>>> getPeople() {
    loadCount++;
    return _store.getPeople();
  }

  Future<Result<T>> _write<T>(Future<Result<T>> Function() apply) async {
    if (gate != null) await gate!.future;
    if (failure != null) return Result.error(failure!);
    return apply();
  }

  @override
  Future<Result<Person>> create(PersonDraft draft) {
    drafts.add((id: null, draft: draft));
    return _write(() => _store.create(draft));
  }

  @override
  Future<Result<Person>> update(String id, PersonDraft draft) {
    drafts.add((id: id, draft: draft));
    return _write(() => _store.update(id, draft));
  }

  @override
  Future<Result<void>> delete(String id) {
    deleted.add(id);
    return _write(() => _store.delete(id));
  }
}

/// [DepartmentRepository] over the [mockDepartments] whose writes the test
/// controls: hold them with [gate], fail them with [failure].
class FakeDepartmentRepository implements DepartmentRepository {
  FakeDepartmentRepository({List<Department>? seed})
    : _store = DepartmentRepositoryMock(latency: Duration.zero, seed: seed);

  final DepartmentRepositoryMock _store;

  Completer<void>? gate;
  AppException? failure;

  /// When set, loading the list fails with this instead.
  AppException? loadFailure;

  /// Every name saved, with the id it was saved over (null for a new queue).
  final List<({String? id, String name})> saves = [];
  final List<String> deleted = [];

  @override
  Future<Result<List<Department>>> getDepartments() async => loadFailure == null
      ? _store.getDepartments()
      : Result.error(loadFailure!);

  Future<Result<T>> _write<T>(Future<Result<T>> Function() apply) async {
    if (gate != null) await gate!.future;
    if (failure != null) return Result.error(failure!);
    return apply();
  }

  @override
  Future<Result<Department>> create(String name) {
    saves.add((id: null, name: name));
    return _write(() => _store.create(name));
  }

  @override
  Future<Result<Department>> rename(String id, String name) {
    saves.add((id: id, name: name));
    return _write(() => _store.rename(id, name));
  }

  @override
  Future<Result<void>> delete(String id) {
    deleted.add(id);
    return _write(() => _store.delete(id));
  }
}

/// [HistoryRepository] over [seedHistory], recording every page asked for.
class FakeHistoryRepository implements HistoryRepository {
  FakeHistoryRepository({List<AuditEvent>? seed})
    : _store = HistoryRepositoryMock(latency: Duration.zero, seed: seed);

  final HistoryRepositoryMock _store;

  AppException? failure;

  final List<({String? businessId, DateTime? from, DateTime? to, int page})>
  calls = [];

  /// When set, exporting fails with this instead.
  AppException? exportFailure;

  /// Completed by the test to let a pending export through.
  Completer<void>? exportGate;

  final List<({String? businessId, DateTime? from, DateTime? to})> exports = [];

  @override
  Future<Result<List<AuditEvent>>> getHistory({
    String? businessId,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int size = 30,
  }) async {
    calls.add((businessId: businessId, from: from, to: to, page: page));
    if (failure != null) return Result.error(failure!);
    return _store.getHistory(
      businessId: businessId,
      from: from,
      to: to,
      page: page,
      size: size,
    );
  }

  @override
  Future<Result<Uint8List>> exportReport({
    String? businessId,
    DateTime? from,
    DateTime? to,
  }) async {
    exports.add((businessId: businessId, from: from, to: to));
    await exportGate?.future;
    if (exportFailure != null) return Result.error(exportFailure!);
    return _store.exportReport(businessId: businessId, from: from, to: to);
  }
}

/// The right option of every question of a seeded assignment, by question id.
Map<String, String> correctAnswersOf(String assignmentId) {
  final seeded = seedAssignments().firstWhere(
    (a) => a.assignment.id == assignmentId,
  );
  return seeded.correctOptions;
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

  /// What a token refresh does, e.g. after the account's role changed.
  void replaceSession(Session session) {
    _session = session;
    _controller.add(session);
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
