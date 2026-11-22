import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/business_dtos.dart';

part 'business_api_service.g.dart';

/// Typed client for `BusinessController` (`/business`): the client companies.
///
/// `BusinessController` has no role check of its own (any signed-in user is
/// let through), so who may write is decided by the app.
@RestApi()
abstract class BusinessApiService {
  factory BusinessApiService(Dio dio, {String? baseUrl}) = _BusinessApiService;

  @GET('/business')
  Future<List<BusinessDetailDto>> getBusinesses();

  /// `cnpj` and `cep` are UNIQUE: a repeat comes back as a 409.
  @POST('/business')
  Future<BusinessDetailDto> createBusiness(@Body() BusinessRequestDto request);

  /// Changes only what is sent. The server ignores `cep` here.
  @PUT('/business/{id}')
  Future<BusinessDetailDto> updateBusiness(
    @Path('id') String id,
    @Body() BusinessRequestDto request,
  );

  /// A 409 when tasks still point at the company.
  @DELETE('/business/{id}')
  Future<void> deleteBusiness(@Path('id') String id);
}
