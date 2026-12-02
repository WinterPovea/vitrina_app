import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/launchers.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/service_card.dart';
import '../../../reviews/domain/repositories/review_repository.dart';
import '../../../reviews/presentation/viewmodels/review_list_view_model.dart';
import '../../../reviews/presentation/widgets/review_tile.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../domain/repositories/specialist_repository.dart';
import '../viewmodels/specialist_detail_view_model.dart';
import '../viewmodels/specialist_services_view_model.dart';
import '../widgets/contact_bar.dart';
import '../widgets/specialist_header.dart';

/// Perfil completo del especialista con 3 secciones remotas independientes:
/// cabecera (`specialist_overview`), servicios (`specialist_services`) y reseñas (`reviews`).
class SpecialistDetailPage extends StatelessWidget {
  const SpecialistDetailPage({super.key, required this.specialistId});

  final String specialistId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (c) => SpecialistDetailViewModel(
            c.read<SpecialistRepository>(),
            specialistId: specialistId,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => SpecialistServicesViewModel(
            c.read<ServiceRepository>(),
            specialistId: specialistId,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => ReviewListViewModel(
            c.read<ReviewRepository>(),
            specialistId: specialistId,
          )..load(),
        ),
      ],
      child: _SpecialistDetailView(specialistId: specialistId),
    );
  }
}

class _SpecialistDetailView extends StatefulWidget {
  const _SpecialistDetailView({required this.specialistId});

  final String specialistId;

  @override
  State<_SpecialistDetailView> createState() => _SpecialistDetailViewState();
}

class _SpecialistDetailViewState extends State<_SpecialistDetailView> {
  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<SpecialistDetailViewModel>().load(),
      context.read<SpecialistServicesViewModel>().load(),
      context.read<ReviewListViewModel>().load(),
    ]);
  }

  Future<void> _openContact(Future<bool> Function() launcher) async {
    var opened = false;
    try {
      opened = await launcher();
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la aplicación')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailVm = context.watch<SpecialistDetailViewModel>();
    final servicesVm = context.watch<SpecialistServicesViewModel>();
    final reviewsVm = context.watch<ReviewListViewModel>();
    final specialist = detailVm.specialist;
    final whatsapp = specialist?.whatsapp?.trim();
    final phone = specialist?.phone?.trim();
    final displayName = specialist?.displayName ?? '';
    final isNotFound = detailVm.status == ViewStatus.error && !detailVm.canRetry;

    return Scaffold(
      appBar: AppBar(
        title: Text(specialist?.displayName ?? 'Perfil del especialista'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                AsyncStateView(
                  status: detailVm.status,
                  errorMessage: detailVm.errorMessage,
                  canRetry: detailVm.canRetry,
                  onRetry: detailVm.load,
                  emptyMessage: 'No encontramos este especialista.',
                  emptyIcon: Icons.person_off_outlined,
                  dataBuilder: (_) => SpecialistHeader(specialist: detailVm.specialist!),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Servicios'),
                const SizedBox(height: AppSpacing.md),
                AsyncStateView(
                  status: servicesVm.status,
                  errorMessage: servicesVm.errorMessage,
                  canRetry: servicesVm.canRetry,
                  onRetry: servicesVm.load,
                  emptyMessage: 'Este especialista aún no ofrece servicios.',
                  emptyIcon: Icons.design_services_outlined,
                  dataBuilder: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < servicesVm.services.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        ServiceCard(
                          service: servicesVm.services[i],
                          selected: servicesVm.selectedServiceId == servicesVm.services[i].id,
                          onSelect: () => servicesVm.select(servicesVm.services[i].id),
                          currencySymbol: r'$',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Reseñas'),
                const SizedBox(height: AppSpacing.md),
                AsyncStateView(
                  status: reviewsVm.status,
                  errorMessage: reviewsVm.errorMessage,
                  canRetry: reviewsVm.canRetry,
                  onRetry: reviewsVm.load,
                  emptyMessage: 'Aún no hay reseñas.',
                  emptyIcon: Icons.rate_review_outlined,
                  dataBuilder: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < reviewsVm.reviews.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        ReviewTile(review: reviewsVm.reviews[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: isNotFound
          ? null
          : ContactBar(
              whatsapp: whatsapp,
              phone: phone,
              onWhatsApp: (whatsapp == null || whatsapp.isEmpty)
                  ? null
                  : () => _openContact(
                        () => Launchers.whatsapp(
                          whatsapp,
                          message: 'Hola $displayName, quisiera consultar sobre tus servicios.',
                        ),
                      ),
              onCall: (phone == null || phone.isEmpty)
                  ? null
                  : () => _openContact(() => Launchers.call(phone)),
              onBook: () => context.push(
                AppRoutes.book(
                  widget.specialistId,
                  serviceId: servicesVm.selectedServiceId,
                ),
              ),
            ),
    );
  }
}
