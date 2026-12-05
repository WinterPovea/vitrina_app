/// Categoría del catálogo gestionada por el administrador.
class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.sortOrder,
  });

  final String id;
  final String organizationId;
  final String name;
  final int sortOrder;
}
