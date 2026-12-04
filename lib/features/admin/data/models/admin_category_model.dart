import '../../domain/entities/admin_category.dart';

class AdminCategoryModel extends AdminCategory {
  AdminCategoryModel.fromJson(Map<String, dynamic> json)
      : super(
          id: json['id'] as String,
          organizationId: json['organization_id'] as String,
          name: json['name'] as String,
          sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
        );
}
