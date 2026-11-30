import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/department_api_service.dart';
import '../../services/api/model/department_request_dto.dart';
import 'department_repository.dart';

/// [DepartmentRepository] over the Spring Boot API.
class DepartmentRepositoryRemote implements DepartmentRepository {
  DepartmentRepositoryRemote({required DepartmentApiService api}) : _api = api;

  final DepartmentApiService _api;

  @override
  Future<Result<List<Department>>> getDepartments() => guardApiCall(() async {
    final departments = await _api.getDepartments();
    return [for (final department in departments) department.toDomain()]
      ..sort(Department.compareByName);
  });

  @override
  Future<Result<Department>> create(String name) => guardApiCall(
    () async => (await _api.createDepartment(
      DepartmentRequestDto(name: name.trim()),
    )).toDomain(),
  );

  @override
  Future<Result<Department>> rename(String id, String name) => guardApiCall(
    () async => (await _api.updateDepartment(
      id,
      DepartmentRequestDto(name: name.trim()),
    )).toDomain(),
  );

  @override
  Future<Result<void>> delete(String id) =>
      guardApiCall(() => _api.deleteDepartment(id));
}
