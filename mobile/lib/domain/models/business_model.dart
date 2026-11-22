import 'package:freezed_annotation/freezed_annotation.dart';

part 'business_model.freezed.dart';

/// The `situation` of a company, as the database allows it
/// (`ck_business_situation`: `ativo`, `pendente`, `concluido`, `desativado`).
enum BusinessSituation {
  active('ativo'),
  pending('pendente'),
  inactive('desativado'),

  /// Only exists on records created elsewhere; the app never offers it.
  completed('concluido');

  const BusinessSituation(this.wire);

  /// The value exactly as the API reads and writes it.
  final String wire;

  /// The ones a person can pick in the form and filter by.
  static const List<BusinessSituation> selectable = [active, pending, inactive];

  /// Parses the API value. The CHECK constraint makes anything else
  /// unreachable; `pending` is the neutral reading of a record nobody has
  /// confirmed, and keeps one odd row from breaking the whole list.
  static BusinessSituation fromWire(String? value) {
    final normalised = value?.trim().toLowerCase();
    for (final situation in values) {
      if (situation.wire == normalised) return situation;
    }
    return pending;
  }
}

/// A client company (`business`), as the Empresas screen shows it.
///
/// Mirrors `com.naty.training.models.Business`. CNPJ, CEP and phone are kept
/// as bare digits; mask them with `utils/masks.dart` to show them.
@freezed
abstract class BusinessModel with _$BusinessModel {
  const factory BusinessModel({
    required String id,
    required String name,

    /// 14 digits. Older records may hold fewer.
    @Default('') String cnpj,
    String? phone,
    String? email,

    /// Unique across companies, and absent (not empty) when unknown.
    String? cep,
    String? address,
    @Default(BusinessSituation.pending) BusinessSituation situation,

    /// Null when the server did not say, which never breaks the screen: such
    /// a company is simply not counted as new.
    DateTime? createdAt,
  }) = _BusinessModel;

  const BusinessModel._();

  /// Whether it was registered in the same month and year as [reference].
  bool isCreatedInMonthOf(DateTime reference) {
    final created = createdAt;
    return created != null &&
        created.year == reference.year &&
        created.month == reference.month;
  }

  /// Orders companies by name, ignoring case.
  static int compareByName(BusinessModel a, BusinessModel b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

/// What the company form produces, for a new company or an edited one.
@freezed
abstract class BusinessDraft with _$BusinessDraft {
  const factory BusinessDraft({
    required String name,

    /// Digits only.
    @Default('') String cnpj,

    /// Digits only.
    @Default('') String cep,
    @Default('') String address,

    /// Digits only, with the area code.
    @Default('') String phone,
    @Default('') String email,
    @Default(BusinessSituation.active) BusinessSituation situation,
  }) = _BusinessDraft;

  const BusinessDraft._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// What keeps this draft from being saved, with the server's limits
  /// (`name` 100, `email` 150, CNPJ 14 digits), or null when it is fine.
  ///
  /// [keepingCnpj] is the CNPJ the company already has: an old record with a
  /// short CNPJ can still be edited as long as that field is left alone.
  String? problem({String? keepingCnpj}) {
    if (name.trim().isEmpty) return 'Informe o nome da empresa.';
    if (name.trim().length > 100) {
      return 'O nome pode ter no máximo 100 caracteres.';
    }
    if (cnpj.length != 14 && cnpj != keepingCnpj) {
      return 'Informe um CNPJ com 14 dígitos.';
    }
    if (cep.isNotEmpty && cep.length != 8) {
      return 'Informe um CEP com 8 dígitos.';
    }
    if (phone.isNotEmpty && phone.length != 10 && phone.length != 11) {
      return 'Informe um telefone válido com DDD.';
    }
    final mail = email.trim();
    if (mail.isNotEmpty && !_email.hasMatch(mail)) {
      return 'Informe um email válido. Exemplo: contato@empresa.com.br';
    }
    if (mail.length > 150) return 'O email pode ter no máximo 150 caracteres.';
    return null;
  }
}
