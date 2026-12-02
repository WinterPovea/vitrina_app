import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/repositories/review_repository.dart';
import '../viewmodels/review_form_view_model.dart';
import 'star_rating_input.dart';

/// Abre la hoja modal para reseñar un turno completado.
/// Devuelve `true` si la reseña fue creada; `null` o `false` si se canceló o falló.
Future<bool?> showReviewFormSheet(
  BuildContext context, {
  required String appointmentId,
  required String specialistId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusSheet),
      ),
    ),
    builder: (sheetContext) => ChangeNotifierProvider(
      create: (c) => ReviewFormViewModel(
        c.read<ReviewRepository>(),
        appointmentId: appointmentId,
        specialistId: specialistId,
      ),
      child: const _ReviewFormSheetContent(),
    ),
  );
}

class _ReviewFormSheetContent extends StatefulWidget {
  const _ReviewFormSheetContent();

  @override
  State<_ReviewFormSheetContent> createState() => _ReviewFormSheetContentState();
}

class _ReviewFormSheetContentState extends State<_ReviewFormSheetContent> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String? _validateComment(String? value) {
    if (value != null && value.trim().length > ReviewFormViewModel.maxCommentLength) {
      return 'El comentario no puede superar los 500 caracteres.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<ReviewFormViewModel>().submit(_commentController.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReviewFormViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.lg + keyboardInset,
        ),
        child: ResponsiveCenter(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Dejar reseña',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Califica tu experiencia con el especialista.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                StarRatingInput(
                  rating: vm.rating,
                  enabled: !vm.isSubmitting,
                  onChanged: vm.setRating,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Comentario (opcional)',
                  controller: _commentController,
                  maxLines: 3,
                  validator: _validateComment,
                  textInputAction: TextInputAction.done,
                ),
                if (vm.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      vm.errorMessage!,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Enviar reseña',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
