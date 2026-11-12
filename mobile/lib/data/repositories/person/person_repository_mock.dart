import '../../../domain/models/app_exception.dart';
import '../../../domain/models/lookups.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../lookup/lookup_repository.dart';
import 'person_repository.dart';

/// In-memory [PersonRepository] for `USE_MOCKS=true` and for tests, over the
/// [mockPeople]. Like the server, a new person is a USER unless a role is
/// given, and the name must be unique.
class PersonRepositoryMock implements PersonRepository {
  PersonRepositoryMock({
    this.latency = const Duration(milliseconds: 400),
    List<Person>? seed,
  }) : _people = [...(seed ?? mockPeople)];

  final Duration latency;
  final List<Person> _people;
  int _nextId = 1;

  @override
  Future<Result<List<Person>>> getPeople() async {
    await Future<void>.delayed(latency);
    return Result.ok(
      [..._people]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    );
  }

  @override
  Future<Result<Person>> create(PersonDraft draft) async {
    await Future<void>.delayed(latency);
    final name = draft.name.trim();
    if (_people.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
      return Result.error(
        ApiException('Já existe um usuário com o nome $name', statusCode: 409),
      );
    }
    final person = Person(
      id: 'person-mock-${_nextId++}',
      name: name,
      email: draft.email.trim().toLowerCase(),
      phone: draft.phone,
      active: draft.active,
      role: draft.role ?? UserRole.user,
      queues: _queuesFor(draft.queueIds ?? const []),
    );
    _people.add(person);
    return Result.ok(person);
  }

  @override
  Future<Result<Person>> update(String id, PersonDraft draft) async {
    await Future<void>.delayed(latency);
    final index = _people.indexWhere((p) => p.id == id);
    if (index == -1) return const Result.error(_notFound);
    final before = _people[index];
    final person = before.copyWith(
      name: draft.name.trim(),
      email: draft.email.trim().toLowerCase(),
      phone: draft.phone,
      active: draft.active,
      role: draft.role ?? before.role,
      queues: draft.queueIds == null
          ? before.queues
          : _queuesFor(draft.queueIds!),
    );
    _people[index] = person;
    return Result.ok(person);
  }

  @override
  Future<Result<void>> delete(String id) async {
    await Future<void>.delayed(latency);
    final before = _people.length;
    _people.removeWhere((p) => p.id == id);
    if (_people.length == before) return const Result.error(_notFound);
    return const Result.ok(null);
  }

  static List<Department> _queuesFor(List<String> ids) => [
    for (final queue in mockDepartments)
      if (ids.contains(queue.id)) queue,
  ];

  static const _notFound = ApiException(
    'Usuário não encontrado',
    statusCode: 404,
  );
}
