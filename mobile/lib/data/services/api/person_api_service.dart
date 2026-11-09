import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/lookup_dtos.dart';
import 'model/person_request_dto.dart';

part 'person_api_service.g.dart';

/// Typed client for `UserController` (`/person`): the people of the company,
/// their role and their queues.
@RestApi()
abstract class PersonApiService {
  factory PersonApiService(Dio dio, {String? baseUrl}) = _PersonApiService;

  @GET('/person')
  Future<List<PersonDto>> getPeople();

  /// Also creates the login account. A role other than USER, or any queue,
  /// needs an admin.
  @POST('/person')
  Future<PersonDto> createPerson(@Body() PersonRequestDto request);

  /// Changes only what is sent.
  @PUT('/person/{id}')
  Future<PersonDto> updatePerson(
    @Path('id') String id,
    @Body() PersonRequestDto request,
  );

  /// Also deletes the login account and takes them off their tasks.
  @DELETE('/person/{id}')
  Future<void> deletePerson(@Path('id') String id);
}
