/// Failure surfaced by the data layer in a form the UI can render.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The device could not reach the API at all (offline, DNS, timeout).
final class NetworkException extends AppException {
  const NetworkException([super.message = 'Unable to reach the server.']);
}

/// Credentials were rejected, or the session expired and could not be renewed.
final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message = 'Invalid credentials.']);
}

/// Authenticated, but the role does not permit the action (RBAC).
final class ForbiddenException extends AppException {
  const ForbiddenException([super.message = 'You do not have access to this.']);
}

/// The API answered with an error status.
final class ApiException extends AppException {
  const ApiException(super.message, {this.statusCode});

  final int? statusCode;
}

/// Anything unexpected, including deserialisation failures.
final class UnknownException extends AppException {
  const UnknownException([super.message = 'Something went wrong.']);
}
