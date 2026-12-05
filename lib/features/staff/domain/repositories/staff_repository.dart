import '../../../appointments/domain/entities/appointment.dart';
import '../entities/offered_service.dart';
import '../entities/schedule_entry.dart';
import '../entities/staff_appointment.dart';
import '../entities/staff_profile.dart';

abstract class StaffRepository {
  /// Obtiene el perfil de especialista vinculado al usuario autenticado.
  Future<StaffProfile> getMySpecialist();

  /// Actualiza los campos editables del perfil del especialista (sin tocar
  /// `is_active`, `profile_id` ni `organization_id`).
  Future<StaffProfile> updateMyProfile({
    required String specialistId,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  });

  /// Lista todos los turnos del especialista ordenados por `start_at`.
  Future<List<StaffAppointment>> getAgenda(String specialistId);

  /// Cambia el estado de un turno y verifica el resultado en el servidor.
  Future<StaffAppointment> setAppointmentStatus(
    String appointmentId,
    AppointmentStatus status,
  );

  /// Servicios que ofrece el especialista con su `price_override` exacto.
  Future<List<OfferedService>> getOfferedServices(String specialistId);

  Future<void> addOfferedService({
    required String specialistId,
    required String serviceId,
    double? priceOverride,
  });

  Future<void> updateOfferedPrice({
    required String specialistId,
    required String serviceId,
    double? priceOverride,
  });

  Future<void> removeOfferedService({
    required String specialistId,
    required String serviceId,
  });

  /// Horario semanal del especialista ordenado por día y hora de inicio.
  Future<List<ScheduleEntry>> getMySchedule(String specialistId);

  /// Agrega un rango horario semanal (traduce `23P01` a conflicto de horario).
  Future<ScheduleEntry> addScheduleEntry({
    required String specialistId,
    required int weekday,
    required String startTime,
    required String endTime,
  });

  Future<void> deleteScheduleEntry(String entryId);
}
