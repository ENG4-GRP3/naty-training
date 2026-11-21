import '../../../domain/models/business_model.dart';
import '../../../utils/result.dart';

/// The client companies of the Empresas screen, over `/business`.
///
/// Every write returns the company as the server saved it.
abstract interface class BusinessRepository {
  /// Every company, by name.
  Future<Result<List<BusinessModel>>> getBusinesses();

  Future<Result<BusinessModel>> create(BusinessDraft draft);

  /// Saves the whole draft over the company with [id].
  Future<Result<BusinessModel>> update(String id, BusinessDraft draft);

  Future<Result<void>> delete(String id);
}
