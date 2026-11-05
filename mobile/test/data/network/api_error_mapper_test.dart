import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/network/api_error_mapper.dart';
import 'package:training/domain/models/app_exception.dart';

void main() {
  final request = RequestOptions(path: '/task');

  DioException answered(int status, [Object? body]) => DioException.badResponse(
    statusCode: status,
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: status, data: body),
  );

  // Shape of the backend's GlobalErrorMessage
  Map<String, Object> errorBody(String message) => {
    'status': 'CONFLICT',
    'message': message,
    'timestamp': '2026-10-26T10:00:00',
  };

  test('403 is a role failure outside sign-in, keeping the server reason', () {
    final error = mapDioException(answered(403, errorBody('Acesso negado')));

    expect(error, isA<ForbiddenException>());
    expect(error.message, 'Acesso negado');
  });

  test('403 during sign-in means bad credentials', () {
    expect(
      mapDioException(answered(403, 'Invalid client request!'), auth: true),
      isA<UnauthorizedException>(),
    );
  });

  test('401 means the session could not be renewed', () {
    expect(mapDioException(answered(401)), isA<UnauthorizedException>());
  });

  test('other statuses carry the status code and the server message', () {
    final error = mapDioException(
      answered(409, errorBody('Já existe um usuário com o nome Ana')),
    );

    expect(error, isA<ApiException>());
    expect((error as ApiException).statusCode, 409);
    expect(error.message, 'Já existe um usuário com o nome Ana');
  });

  test(
    'a body that is not a GlobalErrorMessage falls back to a generic text',
    () {
      final error = mapDioException(answered(500, 'boom')) as ApiException;

      expect(error.statusCode, 500);
      expect(error.message, genericApiMessage);
    },
  );

  test('no answer at all is a network problem', () {
    expect(
      mapDioException(
        DioException.connectionError(
          requestOptions: request,
          reason: 'refused',
        ),
      ),
      isA<NetworkException>(),
    );
  });
}
