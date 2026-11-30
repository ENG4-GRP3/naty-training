/// Hierarchical RBAC roles, mirroring the `permission.description` values
/// seeded by `V4__Populate_table_permissions.sql` and carried in the JWT
/// `roles` claim.
///
/// Visibility widens down the list: a [supervisor] sees everything a [user]
/// sees plus their team's data, and an [admin] sees the whole company.
enum UserRole {
  user('COMMMON_USER'),
  supervisor('SUPERVISOR'),
  admin('ADMIN');

  const UserRole(this.authority);

  /// Authority string exactly as the backend issues it.
  ///
  /// `COMMMON_USER` is misspelled in the database seed; [fromAuthority] also
  /// accepts the corrected spelling so the app keeps working if that is fixed.
  final String authority;

  static const _aliases = <String, UserRole>{
    'COMMMON_USER': UserRole.user,
    'COMMON_USER': UserRole.user,
    'USER': UserRole.user,
    'SUPERVISOR': UserRole.supervisor,
    'ADMIN': UserRole.admin,
  };

  /// Parses one authority, tolerating an optional Spring `ROLE_` prefix.
  /// Returns `null` for values this app does not know about.
  static UserRole? fromAuthority(String authority) {
    var normalised = authority.trim().toUpperCase();
    if (normalised.startsWith('ROLE_')) {
      normalised = normalised.substring(5);
    }
    return _aliases[normalised];
  }

  static Set<UserRole> parseAll(Iterable<String> authorities) =>
      authorities.map(fromAuthority).nonNulls.toSet();

  /// ADMIN or SUPERVISOR: the roles that see other people's data, the people
  /// themselves and the companies. A USER only reaches what is theirs.
  bool get isPrivileged => this != UserRole.user;

  /// Whether this role may act on data owned by [other].
  bool canManage(UserRole other) => index > other.index;
}
