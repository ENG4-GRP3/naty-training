import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/models/app_exception.dart';
import '../../utils/result.dart';

/// Runs one API call and reports the outcome as a [Result], so repositories
/// never leak a [DioException] to the ViewModels.
Future<Result<T>> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return Result.ok(await call());
  } on DioException catch (e, stackTrace) {
    return Result.error(mapDioException(e), stackTrace);
  } on Object catch (e, stackTrace) {
    // Most likely a payload that did not match its DTO
    return Result.error(UnknownException(e.toString()), stackTrace);
  }
}

/// Turns a failed request into the [AppException] the UI renders.
///
/// An HTTP status is the most specific thing we know, so it wins whenever the
/// server answered at all — including when the body failed to parse and Dio
/// reported the failure as `unknown`.
///
/// Pass [auth] for sign-in: `AuthController` answers 403 for bad credentials,
/// where everywhere else 403 means the role does not allow the action.
AppException mapDioException(DioException e, {bool auth = false}) {
  final status = e.response?.statusCode;
  if (status != null) {
    final message = _serverMessage(e);
    return switch (status) {
      401 => const UnauthorizedException(),
      403 when auth => const UnauthorizedException(),
      403 when message != null => ForbiddenException(message),
      403 => const ForbiddenException(),
      // The HTTP reason phrase is English, so it is not used as a fallback
      _ => ApiException(message ?? genericApiMessage, statusCode: status),
    };
  }

  return switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError => const NetworkException(),
    DioExceptionType.badCertificate => const NetworkException(
      'The server certificate was rejected.',
    ),
    DioExceptionType.cancel => const UnknownException(
      'The request was cancelled.',
    ),
    DioExceptionType.badResponse ||
    DioExceptionType.unknown => const NetworkException(),
  };
}

/// Shown when the server failed without saying why.
const genericApiMessage = 'Não foi possível concluir a operação.';

/// The `message` of the backend's `GlobalErrorMessage`, when the body is one.
/// Those messages are written for end users (pt-BR), so they can be shown.
String? _serverMessage(DioException e) => switch (_decoded(e.response?.data)) {
  {'message': final String message} when message.isNotEmpty => message,
  _ => null,
};

/// A call that asks for bytes gets its error as bytes too, undecoded.
Object? _decoded(Object? body) {
  if (body is! List<int>) return body;
  try {
    return jsonDecode(utf8.decode(body));
  } on FormatException {
    return null;
  }
}
