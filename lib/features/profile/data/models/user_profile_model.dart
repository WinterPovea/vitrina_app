import '../../domain/entities/user_profile.dart';
import '../../domain/entities/user_role.dart';

class UserProfileModel extends UserProfile {
  UserProfileModel.fromJson(Map<String, dynamic> json)
      : super(
          id: json['id'] as String,
          organizationId: json['organization_id'] as String,
          fullName: json['full_name'] as String?,
          phone: json['phone'] as String?,
          role: UserRole.fromString(json['role'] as String?),
        );
}
