import '../../../domain/models/business_model.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/business_api_service.dart';
import '../../services/api/model/business_dtos.dart';
import 'business_repository.dart';

/// [BusinessRepository] over the Spring Boot API.
class BusinessRepositoryRemote implements BusinessRepository {
  BusinessRepositoryRemote({required BusinessApiService api}) : _api = api;

  final BusinessApiService _api;

  @override
  Future<Result<List<BusinessModel>>> getBusinesses() => guardApiCall(() async {
    final businesses = await _api.getBusinesses();
    return [for (final business in businesses) business.toDomain()]
      ..sort(BusinessModel.compareByName);
  });

  @override
  Future<Result<BusinessModel>> create(BusinessDraft draft) => guardApiCall(
    () async => (await _api.createBusiness(
      BusinessRequestDto.fromDraft(draft, creating: true),
    )).toDomain(),
  );

  @override
  Future<Result<BusinessModel>> update(String id, BusinessDraft draft) =>
      guardApiCall(
        () async => (await _api.updateBusiness(
          id,
          BusinessRequestDto.fromDraft(draft, creating: false),
        )).toDomain(),
      );

  @override
  Future<Result<void>> delete(String id) =>
      guardApiCall(() => _api.deleteBusiness(id));
}
