import '../../domain/models/app_exception.dart';

/// The sentence shown to the user when something they asked for failed.
///
/// Plain Dart, so ViewModels can use it as well as widgets.
String errorMessageFor(Object error) => switch (error) {
  NetworkException() => 'Erro ao conectar com o servidor.',
  UnauthorizedException() => 'Sua sessão expirou. Entre novamente.',
  ForbiddenException() => 'Você não tem permissão para fazer isso.',
  // The backend writes these for end users, in Portuguese
  ApiException(:final message) => message,
  _ => 'Algo deu errado. Tente novamente.',
};
