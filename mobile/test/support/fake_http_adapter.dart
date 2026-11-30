import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Serves canned HTTP responses so tests can drive Dio and the generated
/// Retrofit client for real, without a socket.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  /// Answers a request, or throws a [DioException] to simulate a transport
  /// failure.
  final FakeResponse Function(RequestOptions options) handler;

  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = handler(options);
    return ResponseBody.fromBytes(
      response.bytes,
      response.statusCode,
      headers: {
        Headers.contentTypeHeader: [response.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeResponse {
  /// Mirrors how Spring serialises a `ResponseEntity`: an object body becomes
  /// JSON, while a bare `String` body (as `AuthController` returns on a
  /// rejected login) goes out as plain text.
  FakeResponse(this.statusCode, Object? body, {String? contentType})
    : bytes = utf8.encode(body is String ? body : jsonEncode(body)),
      contentType =
          contentType ??
          (body is String
              ? Headers.textPlainContentType
              : Headers.jsonContentType);

  /// A binary body, such as a PDF.
  FakeResponse.binary(this.statusCode, this.bytes, {required this.contentType});

  final int statusCode;
  final Uint8List bytes;
  final String contentType;
}
