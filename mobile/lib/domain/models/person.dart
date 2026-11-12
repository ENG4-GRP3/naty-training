import 'package:freezed_annotation/freezed_annotation.dart';

import 'lookups.dart';
import 'user_role.dart';

part 'person.freezed.dart';

/// Someone in the company (`person`), with the role of their login account
/// and the queues they belong to. Tasks assigned to a queue reach them.
@freezed
abstract class Person with _$Person {
  const factory Person({
    required String id,
    required String name,
    String? email,
    String? phone,

    /// Inactive people can't sign in, so they are not offered for new work.
    @Default(true) bool active,

    /// Their account's highest role; null when the server did not say.
    UserRole? role,
    @Default(<Department>[]) List<Department> queues,
  }) = _Person;
}

/// What the user form produces, for a new person or an edited one.
@freezed
abstract class PersonDraft with _$PersonDraft {
  const factory PersonDraft({
    required String name,
    @Default('') String email,

    /// Digits only, with the area code.
    @Default('') String phone,
    @Default(true) bool active,

    /// Required for a new person; empty on an edit keeps the current one.
    @Default('') String password,

    /// Only admins send these; null leaves them as they are.
    UserRole? role,
    List<String>? queueIds,
  }) = _PersonDraft;

  const PersonDraft._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// What keeps this draft from being saved, with the web form's checks.
  String? problemFor({required bool creating}) {
    final missing =
        name.trim().isEmpty ||
        email.trim().isEmpty ||
        phone.isEmpty ||
        (creating && password.isEmpty);
    if (missing) {
      return creating
          ? 'Nome, email, telefone e senha são obrigatórios.'
          : 'Nome, email e telefone são obrigatórios.';
    }
    if (!_email.hasMatch(email.trim())) {
      return 'Informe um email válido. Exemplo: usuario@gmail.com';
    }
    if (phone.length != 10 && phone.length != 11) {
      return 'Informe um telefone válido com DDD.';
    }
    return null;
  }
}
