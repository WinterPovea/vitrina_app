import '../../../appointments/domain/entities/appointment.dart';

/// Turno visto desde la agenda del especialista (incluye datos del cliente).
class StaffAppointment {
  const StaffAppointment({
    required this.id,
    required this.specialistId,
    required this.serviceId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.price,
    this.notes,
    this.serviceName,
    this.clientName,
    this.clientPhone,
  });

  final String id;
  final String specialistId;
  final String serviceId;
  final DateTime startAt;
  final DateTime endAt;
  final AppointmentStatus status;
  final double? price;
  final String? notes;
  final String? serviceName;
  final String? clientName;
  final String? clientPhone;

  bool get isActive =>
      status == AppointmentStatus.pending ||
      status == AppointmentStatus.confirmed;

  bool get canConfirm => status == AppointmentStatus.pending;
  bool get canComplete => status == AppointmentStatus.confirmed;
  bool get canCancel => isActive;
}
