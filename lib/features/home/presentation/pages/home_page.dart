import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/service_card.dart';
import '../../../../shared/widgets/specialist_card.dart';
import '../../../organization/domain/repositories/organization_repository.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../../specialists/domain/repositories/specialist_repository.dart';
import '../viewmodels/home_view_model.dart';
import '../widgets/category_chip_row.dart';
import '../widgets/home_hero.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => HomeViewModel(
        c.read<OrganizationRepository>(),
        c.read<ServiceRepository>(),
        c.read<SpecialistRepository>(),
      )..load(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  String _symbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'USD':
        return r'$';
      case 'EUR':
        return '€';
      default:
        return '$currency ';
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final org = vm.organization;
    final currencySymbol = _symbol(org?.currency ?? 'USD');

    final theme = Theme.of(context);
    final headerName = org?.name ?? Brand.appName;
    final logoUrl = org?.logoUrl?.trim();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.screen,
        title: Row(
          children: [
            // Usa logoUrl remoto si existe; si no, muestra el logo local de la marca con respaldo a inicial.
            if (logoUrl != null && logoUrl.isNotEmpty)
              AvatarImage(name: headerName, url: logoUrl, radius: 18)
            else
              ClipOval(
                child: Image.asset(
                  Brand.logoAsset,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => AvatarImage(name: headerName, radius: 18),
                ),
              ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Text(
                headerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: AsyncStateView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          canRetry: vm.canRetry,
          onRetry: vm.load,
          emptyMessage: 'Aún no hay servicios ni especialistas disponibles.',
          emptyIcon: Icons.storefront_outlined,
          dataBuilder: (_) => RefreshIndicator(
            onRefresh: vm.load,
            child: ResponsiveCenter(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.lg,
                ),
                children: [
                  HomeHero(
                    organization: org,
                    onExplore: () => context.go(AppRoutes.specialists),
                  ),
                  if (vm.categories.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const SectionHeader(title: 'Categorías'),
                    const SizedBox(height: AppSpacing.sm),
                    CategoryChipRow(
                      categories: vm.categories,
                      onCategoryTap: (_) => context.go(AppRoutes.specialists),
                    ),
                  ],
                  if (vm.featuredServices.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(
                      title: 'Servicios destacados',
                      actionLabel: 'Ver todos',
                      onAction: () => context.go(AppRoutes.specialists),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (var i = 0; i < vm.featuredServices.length; i++) ...[
                      ServiceCard(
                        service: vm.featuredServices[i],
                        currencySymbol: currencySymbol,
                      ),
                      if (i < vm.featuredServices.length - 1) const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                  if (vm.topSpecialists.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const SectionHeader(title: 'Especialistas destacados'),
                    const SizedBox(height: AppSpacing.sm),
                    for (var i = 0; i < vm.topSpecialists.length; i++) ...[
                      SpecialistCard(
                        specialist: vm.topSpecialists[i],
                        onTap: () => context.go(AppRoutes.specialistDetail(vm.topSpecialists[i].id)),
                      ),
                      if (i < vm.topSpecialists.length - 1) const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
