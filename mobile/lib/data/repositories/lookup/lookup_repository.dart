import '../../../domain/models/lookups.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/lookup_api_service.dart';
import '../task/task_repository_mock.dart';

/// Companies, queues and people to pick from in forms and filters.
abstract interface class LookupRepository {
  Future<Result<List<Business>>> getBusinesses();

  Future<Result<List<Department>>> getDepartments();

  /// Everyone a task can be assigned to, by name.
  Future<Result<List<Person>>> getPeople();
}

class LookupRepositoryRemote implements LookupRepository {
  LookupRepositoryRemote({required LookupApiService api}) : _api = api;

  final LookupApiService _api;

  @override
  Future<Result<List<Business>>> getBusinesses() => guardApiCall(() async {
    final businesses = await _api.getBusinesses();
    return [for (final business in businesses) business.toDomain()]
      ..sort((a, b) => a.name.compareTo(b.name));
  });

  @override
  Future<Result<List<Department>>> getDepartments() => guardApiCall(() async {
    final departments = await _api.getDepartments();
    return [for (final department in departments) department.toDomain()]
      ..sort((a, b) => a.name.compareTo(b.name));
  });

  @override
  Future<Result<List<Person>>> getPeople() => guardApiCall(() async {
    final people = await _api.getPeople();
    return [for (final person in people) person.toDomain()]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });
}

/// The queues of the mock data, as `GET /department` lists them.
const mockDepartments = [
  Department(id: 'department-Administrador', name: 'Administrador'),
  Department(id: 'department-Analista', name: 'Analista'),
  Department(id: 'department-Comercial', name: 'Comercial'),
  Department(id: 'department-Master', name: 'Master'),
  Department(id: 'department-Suporte', name: 'Suporte'),
];

/// The people responsible for the [seedTasks], as `GET /person` lists them.
const mockPeople = [
  Person(
    id: 'person-Carlos',
    name: 'Carlos',
    email: 'carlos@naty.com.br',
    phone: '45999990001',
    role: UserRole.user,
    queues: [Department(id: 'department-Suporte', name: 'Suporte')],
  ),
  Person(
    id: 'person-Marina',
    name: 'Marina',
    email: 'marina@naty.com.br',
    phone: '45999990002',
    role: UserRole.supervisor,
    queues: [
      Department(id: 'department-Analista', name: 'Analista'),
      Department(id: 'department-Suporte', name: 'Suporte'),
    ],
  ),
  Person(
    id: 'person-Natália',
    name: 'Natália',
    email: 'natalia@naty.com.br',
    phone: '45999990003',
    role: UserRole.admin,
    queues: [Department(id: 'department-Administrador', name: 'Administrador')],
  ),
  Person(
    id: 'person-Rafael',
    name: 'Rafael',
    email: 'rafael@naty.com.br',
    phone: '4533330004',
    role: UserRole.user,
    queues: [Department(id: 'department-Master', name: 'Master')],
  ),
];

/// The [mockPeople] in the queue with [departmentId] (`department-<name>`).
List<Person> mockQueueMembers(String departmentId) => [
  for (final person in mockPeople)
    if (person.queues.any((queue) => queue.id == departmentId)) person,
];

/// The companies, queues and people that appear in [seedTasks].
class LookupRepositoryMock implements LookupRepository {
  LookupRepositoryMock({this.latency = const Duration(milliseconds: 300)});

  final Duration latency;

  @override
  Future<Result<List<Business>>> getBusinesses() async {
    await Future<void>.delayed(latency);
    final byId = {
      for (final task in seedTasks())
        task.businessId!: Business(
          id: task.businessId!,
          name: task.businessName,
        ),
    };
    return Result.ok(
      byId.values.toList()..sort((a, b) => a.name.compareTo(b.name)),
    );
  }

  @override
  Future<Result<List<Department>>> getDepartments() async {
    await Future<void>.delayed(latency);
    return const Result.ok(mockDepartments);
  }

  @override
  Future<Result<List<Person>>> getPeople() async {
    await Future<void>.delayed(latency);
    return const Result.ok(mockPeople);
  }
}
