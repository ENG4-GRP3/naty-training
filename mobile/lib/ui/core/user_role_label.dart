import '../../domain/models/user_role.dart';

/// How a role is called in the app, matching the web's access levels.
extension UserRoleLabel on UserRole {
  String get label => switch (this) {
    UserRole.admin => 'Administrador',
    UserRole.supervisor => 'Supervisor',
    UserRole.user => 'Usuário',
  };
}
