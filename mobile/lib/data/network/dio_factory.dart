import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';

/// Builds the [Dio] instances used by the app.
///
/// Two are created on purpose (see `config/dependencies.dart`): an
/// authenticated one carrying the bearer token, and a bare one used to renew
/// the token — otherwise a 401 during refresh would recurse forever.
abstract final class DioFactory {
  static Dio create({List<Interceptor> interceptors = const []}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.addAll(interceptors);

    if (AppConfig.enableNetworkLogging) {
      dio.interceptors.add(
        _TextLogInterceptor(
          request: false,
          requestHeader: false,
          requestBody: true,
          responseHeader: false,
          responseBody: true,
          logPrint: (object) => debugPrint('[dio] $object'),
        ),
      );
    }

    return dio;
  }
}

/// Leaves binary bodies out of the log: a PDF would print as one number per
/// byte.
class _TextLogInterceptor extends LogInterceptor {
  _TextLogInterceptor({
    super.request,
    super.requestHeader,
    super.requestBody,
    super.responseHeader,
    super.responseBody,
    super.logPrint,
  });

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (response.requestOptions.responseType != ResponseType.bytes) {
      return super.onResponse(response, handler);
    }
    logPrint('*** Response *** ${response.realUri} (binary)');
    handler.next(response);
  }
}
