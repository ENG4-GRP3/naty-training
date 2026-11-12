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
}
