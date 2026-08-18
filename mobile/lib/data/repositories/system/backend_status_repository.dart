import 'package:dio/dio.dart';

import '../../../config/app_config.dart';
import '../../../domain/models/app_exception.dart';
import '../../../utils/result.dart';

/// Answers "can this device actually reach the API?".
///
/// Useful on first run, where an emulator often cannot see the host's
/// docker-compose backend until [AppConfig.apiBaseUrl] is pointed at the right
/// loopback alias.
abstract interface class BackendStatusRepository {
  Future<Result<String>> ping();
}

class BackendStatusRepositoryRemote implements BackendStatusRepository {
  BackendStatusRepositoryRemote(this._dio);

  final Dio _dio;

  @override
  Future<Result<String>> ping() async {
    try {
      // Any HTTP answer proves reachability, including 401/404 — the app is
      // probing the socket, not an endpoint contract.
      await _dio.get<void>('/', options: Options(validateStatus: (_) => true));
      return Result.ok(AppConfig.apiBaseUrl);
    } on DioException catch (e, stackTrace) {
      return Result.error(
        NetworkException('Cannot reach ${AppConfig.apiBaseUrl} — ${e.message}'),
        stackTrace,
      );
    }
  }
}
