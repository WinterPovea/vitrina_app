import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_service.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../models/user_profile_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._api);

  final ApiService _api;

  @override
  Future<UserProfile> getMyProfile() => _api.guard(() async {
        final uid = _api.currentUserId;
        if (uid == null || uid.isEmpty) {
          throw const AppException(
            AppErrorType.auth,
            'No hay una sesión activa.',
          );
        }
        final row = await _api.client
            .from('profiles')
            .select('id, organization_id, full_name, phone, role')
            .eq('id', uid)
            .single();
        return UserProfileModel.fromJson(row);
      });
}
