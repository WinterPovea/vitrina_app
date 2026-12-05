import 'user_role.dart';

/// Perfil de usuario almacenado en `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.organizationId,
    required this.role,
    this.fullName,
    this.phone,
  });

  final String id;
  final String organizationId;
  final String? fullName;
  final String? phone;
  final UserRole role;
}
