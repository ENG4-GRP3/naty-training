import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';

/// Companies to choose from in the task form and the Filtrar sheet.
final businessesProvider = FutureProvider<List<Business>>((ref) async {
  final result = await ref.watch(lookupRepositoryProvider).getBusinesses();
  return switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
});

/// Queues ("filas") a task can be tagged with, or assigned to.
final departmentsProvider = FutureProvider<List<Department>>((ref) async {
  final result = await ref.watch(lookupRepositoryProvider).getDepartments();
  return switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
});

/// People a task can be assigned to.
final peopleProvider = FutureProvider<List<Person>>((ref) async {
  final result = await ref.watch(lookupRepositoryProvider).getPeople();
  return switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
});
