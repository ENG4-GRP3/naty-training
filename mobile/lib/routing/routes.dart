/// Named routes. Keep every path here so deep links and tests share one source.
abstract final class Routes {
  /// Sign-in, and where the app lands whenever the session ends. It is `/`
  /// because `initialRoute` pushes every parent of a nested path first.
  static const String login = '/';

  /// The signed-in app: [dashboard] and [tasks] open the same navigation shell
  /// on different tabs.
  static const String dashboard = '/dashboard';

  static const String tasks = '/tasks';

  /// Opened from the Canceladas button on [tasks]; outside the shell, so
  /// its own button is the way back. Not for a USER.
  static const String cancelledTasks = '/tasks/cancelled';

  /// Opened from Perfil, outside the shell; Back returns to it.
  static const String changePassword = '/profile/password';

  /// Password recovery, opened from the sign-in screen.
  static const String forgotPassword = '/forgot-password';

  /// The quiz of one assignment, opened from Minhas Tarefas. Its argument is
  /// the assignment id.
  static const String quiz = '/quiz';

  /// The deployment timeline, opened from the Dashboard; Back returns to it.
  static const String history = '/history';

  /// The companies (Empresas), opened from the Dashboard; Back returns to it.
  /// Not for a USER.
  static const String business = '/business';

  /// The queues (Filas), opened from Usuários by an admin; Back returns to it.
  /// Not for a USER.
  static const String departments = '/departments';

  // Planned, as the features land:
  // static const String board = '/board';
  // static const String taskDetail = '/task';
}
