import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_service.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/admin_appointment.dart';
import '../../domain/entities/admin_category.dart';
import '../../domain/entities/admin_service.dart';
import '../../domain/entities/admin_specialist.dart';
import '../../domain/repositories/admin_repository.dart';
import '../models/admin_appointment_model.dart';
import '../models/admin_category_model.dart';
import '../models/admin_service_model.dart';
import '../models/admin_specialist_model.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._api, this._organizationId);

  final ApiService _api;
  final String _organizationId;

  static const _overviewView = 'specialist_overview';
  static const _appointmentSelect =
      '*, specialists(display_name), services(name), profiles!client_id(full_name, phone)';

  static String? _cleanOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  Future<List<AdminSpecialist>> getAllSpecialists() => _api.guard(() async {
        final rows = await _api.client
            .from(_overviewView)
            .select()
            .order('is_active', ascending: false)
            .order('display_name', ascending: true);
        return rows
            .map<AdminSpecialist>(AdminSpecialistModel.fromJson)
            .toList();
      });

  @override
  Future<AdminSpecialist> addSpecialist({
    required String email,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  }) =>
      _api.guard(() async {
        final res = await _api.client.rpc(
          'admin_add_specialist',
          params: {
            'p_email': email.trim(),
            'p_display_name': displayName.trim(),
            'p_title': _cleanOptional(title),
            'p_bio': _cleanOptional(bio),
            'p_avatar_url': _cleanOptional(avatarUrl),
            'p_phone': _cleanOptional(phone),
            'p_whatsapp': _cleanOptional(whatsapp),
            'p_years_experience': yearsExperience,
          },
        );
        return AdminSpecialistModel.fromJson(res as Map<String, dynamic>);
      });

  @override
  Future<void> setSpecialistActive(String specialistId, bool active) =>
      _api.guard(() async {
        await _api.client.rpc(
          'admin_set_specialist_active',
          params: {
            'p_specialist_id': specialistId,
            'p_active': active,
          },
        );
      });

  @override
  Future<AdminSpecialist> updateSpecialist({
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
        return AdminSpecialistModel.fromJson(row);
      });

  @override
  Future<List<AdminService>> getAllServices() => _api.guard(() async {
        final rows = await _api.client
            .from('services')
            .select()
            .order('is_active', ascending: false)
            .order('name', ascending: true);
        return rows.map<AdminService>(AdminServiceModel.fromJson).toList();
      });

  @override
  Future<AdminService> createService({
    required String name,
    required int durationMinutes,
    required double price,
    String? description,
    String? categoryId,
    String? imageUrl,
  }) =>
      _api.guard(() async {
        final row = await _api.client
            .from('services')
            .insert({
              'organization_id': _organizationId,
              'name': name.trim(),
              'duration_minutes': durationMinutes,
              'price': price,
              'description': _cleanOptional(description),
              'category_id': _cleanOptional(categoryId),
              'image_url': _cleanOptional(imageUrl),
              'is_active': true,
            })
            .select()
            .single();
        return AdminServiceModel.fromJson(row);
      });

  @override
  Future<AdminService> updateService({
    required String serviceId,
    required String name,
    required int durationMinutes,
    required double price,
    String? description,
    String? categoryId,
    String? imageUrl,
  }) =>
      _api.guard(() async {
        final row = await _api.client
            .from('services')
            .update({
              'name': name.trim(),
              'duration_minutes': durationMinutes,
              'price': price,
              'description': _cleanOptional(description),
              'category_id': _cleanOptional(categoryId),
              'image_url': _cleanOptional(imageUrl),
            })
            .eq('id', serviceId)
            .select()
            .single();
        return AdminServiceModel.fromJson(row);
      });

  @override
  Future<void> setServiceActive(String serviceId, bool active) =>
      _api.guard(() async {
        await _api.client
            .from('services')
            .update({'is_active': active}).eq('id', serviceId);
      });

  @override
  Future<List<AdminCategory>> getAllCategories() => _api.guard(() async {
        final rows = await _api.client
            .from('categories')
            .select()
            .order('sort_order', ascending: true)
            .order('name', ascending: true);
        return rows.map<AdminCategory>(AdminCategoryModel.fromJson).toList();
      });

  @override
  Future<AdminCategory> createCategory({
    required String name,
    int sortOrder = 0,
  }) =>
      _api.guard(() async {
        final row = await _api.client
            .from('categories')
            .insert({
              'organization_id': _organizationId,
              'name': name.trim(),
              'sort_order': sortOrder,
            })
            .select()
            .single();
        return AdminCategoryModel.fromJson(row);
      });

  @override
  Future<AdminCategory> updateCategory({
    required String categoryId,
    required String name,
    required int sortOrder,
  }) =>
      _api.guard(() async {
        final row = await _api.client
            .from('categories')
            .update({
              'name': name.trim(),
              'sort_order': sortOrder,
            })
            .eq('id', categoryId)
            .select()
            .single();
        return AdminCategoryModel.fromJson(row);
      });

  @override
  Future<List<AdminAppointment>> getAllAppointments() => _api.guard(() async {
        final rows = await _api.client
            .from('appointments')
            .select(_appointmentSelect)
            .order('start_at', ascending: false);
        return rows
            .map<AdminAppointment>(AdminAppointmentModel.fromJson)
            .toList();
      });

  @override
  Future<AdminAppointment> setAppointmentStatus(
    String appointmentId,
    AppointmentStatus status,
  ) =>
      _api.guard(() async {
        await _api.client
            .from('appointments')
            .update({'status': status.name}).eq('id', appointmentId);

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

        final updated = AdminAppointmentModel.fromJson(row);
        if (updated.status != status) {
          throw const AppException(
            AppErrorType.auth,
            'No se pudo actualizar el estado del turno.',
          );
        }
        return updated;
      });
}
