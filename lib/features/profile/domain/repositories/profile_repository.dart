import '../entities/user_profile.dart';

abstract class ProfileRepository {
  /// Consulta el perfil del usuario autenticado (incluyendo su rol).
  Future<UserProfile> getMyProfile();
}
