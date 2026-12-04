import '../../../appointments/domain/entities/appointment.dart';

/// Turno de la organización visto desde el panel de administración.
class AdminAppointment {
  const AdminAppointment({
    required this.id,
    required this.specialistId,
    required this.serviceId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.price,
    this.notes,
    this.specialistName,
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
  final String? specialistName;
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
