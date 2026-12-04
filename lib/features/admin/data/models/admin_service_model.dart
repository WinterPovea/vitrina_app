import '../../domain/entities/admin_service.dart';

class AdminServiceModel extends AdminService {
  AdminServiceModel.fromJson(Map<String, dynamic> json)
      : super(
          id: json['id'] as String,
          organizationId: json['organization_id'] as String,
          categoryId: json['category_id'] as String?,
          name: json['name'] as String,
          description: json['description'] as String?,
          durationMinutes: (json['duration_minutes'] as num).toInt(),
          price: (json['price'] as num).toDouble(),
          imageUrl: json['image_url'] as String?,
          isActive: (json['is_active'] as bool?) ?? true,
        );
}
