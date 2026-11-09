import '../../../domain/models/person.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/model/person_request_dto.dart';
import '../../services/api/person_api_service.dart';

/// The people of the company, for the Usuários tab.
///
/// Every write returns the person as the server saved it, role and queues
/// included.
abstract interface class PersonRepository {
  /// Everyone, by name.
  Future<Result<List<Person>>> getPeople();

  /// Creates the person and their login account.
  Future<Result<Person>> create(PersonDraft draft);

  /// Changes what the draft sends; see [PersonDraft] for what is left alone.
  Future<Result<Person>> update(String id, PersonDraft draft);

  Future<Result<void>> delete(String id);
}

class PersonRepositoryRemote implements PersonRepository {
  PersonRepositoryRemote({required PersonApiService api}) : _api = api;

  final PersonApiService _api;

  @override
  Future<Result<List<Person>>> getPeople() => guardApiCall(() async {
    final people = await _api.getPeople();
    return [for (final person in people) person.toDomain()]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });

  @override
  Future<Result<Person>> create(PersonDraft draft) => guardApiCall(
    () async =>
        (await _api.createPerson(PersonRequestDto.fromDraft(draft))).toDomain(),
  );

  @override
  Future<Result<Person>> update(String id, PersonDraft draft) => guardApiCall(
    () async => (await _api.updatePerson(
      id,
      PersonRequestDto.fromDraft(draft),
    )).toDomain(),
  );

  @override
  Future<Result<void>> delete(String id) =>
      guardApiCall(() => _api.deletePerson(id));
}
