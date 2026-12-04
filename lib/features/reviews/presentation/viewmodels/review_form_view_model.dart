import 'package:flutter/foundation.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/repositories/review_repository.dart';

/// ViewModel de formulario para crear una reseña de un turno completado.
/// Las reglas de negocio de elegibilidad (turno propio y `completed`) y unicidad
/// viven en la BD; aquí solo se valida la entrada del usuario.
class ReviewFormViewModel extends ChangeNotifier {
  ReviewFormViewModel(
    this._repository, {
    required this.appointmentId,
    required this.specialistId,
  });

  static const int minRating = 1;
  static const int maxRating = 5;
  static const int maxCommentLength = 500;

  final ReviewRepository _repository;
  final String appointmentId;
  final String specialistId;

  int _rating = 0;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _disposed = false;

  int get rating => _rating;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  void setRating(int value) {
    final normalized = value.clamp(0, maxRating);
    if (_rating == normalized && _errorMessage == null) return;
    _rating = normalized;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Valida calificación (1..5) y comentario (≤ 500 caracteres) antes de enviar.
  /// Devuelve `true` si la reseña se creó correctamente, o `false` si hubo error.
  Future<bool> submit(String? comment) async {
    if (_isSubmitting) return false;

    if (_rating < minRating || _rating > maxRating) {
      const exception = AppException(
        AppErrorType.validation,
        'Selecciona una calificación entre 1 y 5 estrellas.',
      );
      _errorMessage = exception.message;
      notifyListeners();
      return false;
    }

    final trimmed = comment?.trim();
    if (trimmed != null && trimmed.length > maxCommentLength) {
      const exception = AppException(
        AppErrorType.validation,
        'El comentario no puede superar los 500 caracteres.',
      );
      _errorMessage = exception.message;
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.create(
        appointmentId: appointmentId,
        specialistId: specialistId,
        rating: _rating,
        comment: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      );
      return true;
    } catch (e) {
      _errorMessage = AppException.from(e).message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
