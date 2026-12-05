import '../../domain/entities/admin_specialist.dart';

class AdminSpecialistModel extends AdminSpecialist {
  AdminSpecialistModel.fromJson(Map<String, dynamic> json)
      : super(
          id: json['id'] as String,
          organizationId: json['organization_id'] as String,
          profileId: json['profile_id'] as String?,
          displayName: json['display_name'] as String,
          title: json['title'] as String?,
          bio: json['bio'] as String?,
          avatarUrl: json['avatar_url'] as String?,
          phone: json['phone'] as String?,
          whatsapp: json['whatsapp'] as String?,
          yearsExperience: (json['years_experience'] as num?)?.toInt(),
          isActive: (json['is_active'] as bool?) ?? true,
          avgRating: (json['avg_rating'] as num?)?.toDouble() ?? 0,
          reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
        );
}
