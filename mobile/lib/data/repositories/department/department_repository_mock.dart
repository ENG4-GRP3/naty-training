import '../../../domain/models/app_exception.dart';
import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../lookup/lookup_repository.dart';
import 'department_repository.dart';

/// In-memory [DepartmentRepository] for `USE_MOCKS=true` and for tests, over
/// the [mockDepartments]. Like the server, names are unique in any case.
class DepartmentRepositoryMock implements DepartmentRepository {
  DepartmentRepositoryMock({
    this.latency = const Duration(milliseconds: 400),
    List<Department>? seed,
  }) : _items = [...(seed ?? mockDepartments)];

  final Duration latency;
  final List<Department> _items;
  int _nextId = 1;

  static const _notFound = ApiException('Fila não encontrada', statusCode: 404);

  @override
  Future<Result<List<Department>>> getDepartments() async {
    await Future<void>.delayed(latency);
    return Result.ok([..._items]..sort(Department.compareByName));
  }

  @override
  Future<Result<Department>> create(String name) async {
    await Future<void>.delayed(latency);
    final trimmed = name.trim();
    if (_taken(trimmed)) return Result.error(_conflict(trimmed));

    final department = Department(
      id: 'department-mock-${_nextId++}',
      name: trimmed,
    );
    _items.add(department);
    return Result.ok(department);
  }

  @override
  Future<Result<Department>> rename(String id, String name) async {
    await Future<void>.delayed(latency);
    final index = _items.indexWhere((d) => d.id == id);
    if (index == -1) return const Result.error(_notFound);
    final trimmed = name.trim();
    if (_taken(trimmed, ignoring: id)) return Result.error(_conflict(trimmed));

    return Result.ok(_items[index] = Department(id: id, name: trimmed));
  }

  @override
  Future<Result<void>> delete(String id) async {
    await Future<void>.delayed(latency);
    final before = _items.length;
    _items.removeWhere((d) => d.id == id);
    if (_items.length == before) return const Result.error(_notFound);
    return const Result.ok(null);
  }

  bool _taken(String name, {String? ignoring}) => _items.any(
    (d) => d.id != ignoring && d.name.toLowerCase() == name.toLowerCase(),
  );

  static ApiException _conflict(String name) =>
      ApiException('Já existe uma fila com o nome $name', statusCode: 409);
}
