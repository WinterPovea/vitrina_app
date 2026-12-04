import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_service.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/offered_service.dart';
import '../../domain/entities/schedule_entry.dart';
import '../../domain/entities/staff_appointment.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';
import '../models/offered_service_model.dart';
import '../models/schedule_entry_model.dart';
import '../models/staff_appointment_model.dart';
import '../models/staff_profile_model.dart';

class StaffRepositoryImpl implements StaffRepository {
  StaffRepositoryImpl(this._api);

  final ApiService _api;

  static const _overviewView = 'specialist_overview';
  static const _appointmentSelect =
      '*, services(name), profiles!client_id(full_name, phone)';

  static String? _cleanOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  Future<StaffProfile> getMySpecialist() => _api.guard(() async {
        final uid = _api.currentUserId;
        if (uid == null || uid.isEmpty) {
          throw const AppException(
            AppErrorType.auth,
            'No hay una sesión activa.',
          );
        }

        final row = await _api.client
            .from(_overviewView)
            .select()
            .eq('profile_id', uid)
            .maybeSingle();

        if (row == null) {
          throw const AppException(
            AppErrorType.notFound,
            'Tu cuenta aún no está vinculada a un perfil de especialista. Contacta al administrador.',
          );
        }

        return StaffProfileModel.fromJson(row);
      });

  @override
  Future<StaffProfile> updateMyProfile({
    required String specialistId,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  }) =>
      _api.guard(() async {
        // Nunca enviar `is_active`, `profile_id` ni `organization_id` (bloqueados por trigger).
        await _api.client.from('specialists').update({
          'display_name': displayName.trim(),
          'title': _cleanOptional(title),
          'bio': _cleanOptional(bio),
          'avatar_url': _cleanOptional(avatarUrl),
          'phone': _cleanOptional(phone),
          'whatsapp': _cleanOptional(whatsapp),
          'years_experience': yearsExperience,
        }).eq('id', specialistId);

        final row = await _api.client
            .from(_overviewView)
            .select()
            .eq('id', specialistId)
            .single();
        return StaffProfileModel.fromJson(row);
      });

  @override
  Future<List<StaffAppointment>> getAgenda(String specialistId) =>
      _api.guard(() async {
        final rows = await _api.client
            .from('appointments')
            .select(_appointmentSelect)
            .eq('specialist_id', specialistId)
            .order('start_at', ascending: true);
        return rows
            .map<StaffAppointment>(StaffAppointmentModel.fromJson)
            .toList();
      });

  @override
  Future<StaffAppointment> setAppointmentStatus(
    String appointmentId,
    AppointmentStatus status,
  ) =>
      _api.guard(() async {
        await _api.client
            .from('appointments')
            .update({'status': status.name}).eq('id', appointmentId);

        // PostgREST responde sin error con 0 filas si el RLS impide actualizar:
        // verificar releyendo el turno.
        final row = await _api.client
            .from('appointments')
            .select(_appointmentSelect)
            .eq('id', appointmentId)
            .maybeSingle();

        if (row == null) {
          throw const AppException(
            AppErrorType.notFound,
            'No se encontró el turno solicitado.',
          );
        }

        final updated = StaffAppointmentModel.fromJson(row);
        if (updated.status != status) {
          throw const AppException(
            AppErrorType.auth,
            'No se pudo actualizar el estado del turno.',
          );
        }

        return updated;
      });

  @override
  Future<List<OfferedService>> getOfferedServices(String specialistId) =>
      _api.guard(() async {
        final rows = await _api.client
            .from('specialist_services')
            .select('service_id, price_override')
            .eq('specialist_id', specialistId);
        return rows.map<OfferedService>(OfferedServiceModel.fromJson).toList();
      });

  @override
  Future<void> addOfferedService({
    required String specialistId,
    required String serviceId,
    double? priceOverride,
  }) =>
      _api.guard(() async {
        await _api.client.from('specialist_services').insert({
          'specialist_id': specialistId,
          'service_id': serviceId,
          'price_override': priceOverride,
        });
      });

  @override
  Future<void> updateOfferedPrice({
    required String specialistId,
    required String serviceId,
    double? priceOverride,
  }) =>
      _api.guard(() async {
        await _api.client
            .from('specialist_services')
            .update({'price_override': priceOverride})
            .eq('specialist_id', specialistId)
            .eq('service_id', serviceId);
      });

  @override
  Future<void> removeOfferedService({
    required String specialistId,
    required String serviceId,
  }) =>
      _api.guard(() async {
        await _api.client
            .from('specialist_services')
            .delete()
            .eq('specialist_id', specialistId)
            .eq('service_id', serviceId);
      });

  @override
  Future<List<ScheduleEntry>> getMySchedule(String specialistId) =>
      _api.guard(() async {
        final rows = await _api.client
            .from('specialist_schedules')
            .select()
            .eq('specialist_id', specialistId)
            .order('weekday', ascending: true)
            .order('start_time', ascending: true);
        return rows.map<ScheduleEntry>(ScheduleEntryModel.fromJson).toList();
      });

  @override
  Future<ScheduleEntry> addScheduleEntry({
    required String specialistId,
    required int weekday,
    required String startTime,
    required String endTime,
  }) =>
      _api.guard(() async {
        try {
          final row = await _api.client
              .from('specialist_schedules')
              .insert({
                'specialist_id': specialistId,
                'weekday': weekday,
                'start_time': startTime,
                'end_time': endTime,
              })
              .select()
              .single();
          return ScheduleEntryModel.fromJson(row);
        } on PostgrestException catch (e) {
          if (e.code == '23P01') {
            throw const AppException(
              AppErrorType.conflict,
              'Ese rango se cruza con otro del mismo día.',
            );
          }
          rethrow;
        }
      });

  @override
  Future<void> deleteScheduleEntry(String entryId) => _api.guard(() async {
        await _api.client
            .from('specialist_schedules')
            .delete()
            .eq('id', entryId);
      });
}
