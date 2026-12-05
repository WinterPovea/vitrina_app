/// Servicio del catálogo gestionado por el administrador (activos e inactivos).
class AdminService {
  const AdminService({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.durationMinutes,
    required this.price,
    required this.isActive,
    this.categoryId,
    this.description,
    this.imageUrl,
  });

  final String id;
  final String organizationId;
  final String? categoryId;
  final String name;
  final String? description;
  final int durationMinutes;
  final double price;
  final String? imageUrl;
  final bool isActive;
}
