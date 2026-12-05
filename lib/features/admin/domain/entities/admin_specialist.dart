/// Especialista visto desde el panel de administración (incluye activos e inactivos).
class AdminSpecialist {
  const AdminSpecialist({
    required this.id,
    required this.organizationId,
    required this.displayName,
    required this.isActive,
    this.profileId,
    this.title,
    this.bio,
    this.avatarUrl,
    this.phone,
    this.whatsapp,
    this.yearsExperience,
    this.avgRating = 0,
    this.reviewCount = 0,
  });

  final String id;
  final String organizationId;
  final String? profileId;
  final String displayName;
  final String? title;
  final String? bio;
  final String? avatarUrl;
  final String? phone;
  final String? whatsapp;
  final int? yearsExperience;
  final bool isActive;
  final double avgRating;
  final int reviewCount;
}
