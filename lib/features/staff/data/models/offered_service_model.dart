import '../../domain/entities/offered_service.dart';

class OfferedServiceModel extends OfferedService {
  OfferedServiceModel.fromJson(Map<String, dynamic> json)
      : super(
          serviceId: json['service_id'] as String,
          priceOverride: (json['price_override'] as num?)?.toDouble(),
        );
}
