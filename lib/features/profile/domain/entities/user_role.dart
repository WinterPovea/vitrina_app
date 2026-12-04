/// Roles soportados por la aplicación (en correspondencia con `public.user_role`).
enum UserRole {
  client,
  specialist,
  admin;

  /// Parseo tolerante: cualquier valor desconocido o nulo cae a [UserRole.client].
  static UserRole fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'specialist':
        return UserRole.specialist;
      case 'admin':
        return UserRole.admin;
      case 'client':
      default:
        return UserRole.client;
    }
  }
}
