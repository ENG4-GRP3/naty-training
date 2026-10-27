import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/me_dtos.dart';

part 'me_api_service.g.dart';

/// Typed client for the backend `MeController`: the caller's own profile.
@RestApi()
abstract class MeApiService {
  factory MeApiService(Dio dio, {String? baseUrl}) = _MeApiService;

  @GET('/user/me')
  Future<MeDto> getMe();

  @PUT('/user/me')
  Future<MeDto> updateMe(@Body() UpdateMeDto request);

  @PUT('/user/me/password')
  Future<void> changePassword(@Body() ChangePasswordDto request);
}
