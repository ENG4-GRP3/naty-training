export 'person.dart';

/// A client company a task is for.
class Business {
  const Business({required this.id, required this.name});

  final String id;
  final String name;
}

/// A queue ("fila") such as Suporte or Administrador, which tasks are tagged
/// with and users belong to.
class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;

  static const maxNameLength = 100;

  /// What keeps [name] from being a queue's name, with the server's rules and
  /// messages; null when nothing does. Only the server knows the other names.
  static String? nameProblem(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Informe o nome da fila.';
    if (trimmed.length > maxNameLength) {
      return 'O nome da fila pode ter no máximo $maxNameLength caracteres.';
    }
    // Tasks store their queues as "Suporte,Analista"
    if (trimmed.contains(',')) return 'O nome da fila não pode ter vírgula.';
    return null;
  }

  static int compareByName(Department a, Department b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());

  @override
  bool operator ==(Object other) =>
      other is Department && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}
