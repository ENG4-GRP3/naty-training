import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/lookup_api_service.dart';
import '../task/task_repository_mock.dart';

/// Companies and queues to pick from in forms and filters.
abstract interface class LookupRepository {
  Future<Result<List<Business>>> getBusinesses();

  Future<Result<List<Department>>> getDepartments();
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
}

/// The companies and queues that appear in [seedTasks].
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
    const names = [
      'Administrador',
      'Analista',
      'Comercial',
      'Master',
      'Suporte',
    ];
    return Result.ok([
      for (final name in names) Department(id: 'department-$name', name: name),
    ]);
  }
}
