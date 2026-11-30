import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';

/// The queues of the Filas screen, over `/department`.
///
/// Every write returns the queue as the server saved it.
abstract interface class DepartmentRepository {
  /// Every queue, by name.
  Future<Result<List<Department>>> getDepartments();

  Future<Result<Department>> create(String name);

  Future<Result<Department>> rename(String id, String name);

  Future<Result<void>> delete(String id);
}
