import '../../../appointments/domain/entities/appointment.dart';
import '../entities/admin_appointment.dart';
import '../entities/admin_category.dart';
import '../entities/admin_service.dart';
import '../entities/admin_specialist.dart';

abstract class AdminRepository {
  // Especialistas
  Future<List<AdminSpecialist>> getAllSpecialists();

  Future<AdminSpecialist> addSpecialist({
    required String email,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  });

  Future<void> setSpecialistActive(String specialistId, bool active);

  Future<AdminSpecialist> updateSpecialist({
    required String specialistId,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  });

  // Catálogo — Servicios
  Future<List<AdminService>> getAllServices();

  Future<AdminService> createService({
    required String name,
    required int durationMinutes,
    required double price,
    String? description,
    String? categoryId,
    String? imageUrl,
  });

  Future<AdminService> updateService({
    required String serviceId,
    required String name,
    required int durationMinutes,
    required double price,
    String? description,
    String? categoryId,
    String? imageUrl,
  });

  Future<void> setServiceActive(String serviceId, bool active);

  // Catálogo — Categorías
  Future<List<AdminCategory>> getAllCategories();

  Future<AdminCategory> createCategory({
    required String name,
    int sortOrder = 0,
  });

  Future<AdminCategory> updateCategory({
    required String categoryId,
    required String name,
    required int sortOrder,
  });

  // Turnos de la organización
  Future<List<AdminAppointment>> getAllAppointments();

  Future<AdminAppointment> setAppointmentStatus(
    String appointmentId,
    AppointmentStatus status,
  );
}
