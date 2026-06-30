import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../domain/credito_model.dart';
import 'credito_viewmodel.dart';

class CreditosScreen extends ConsumerStatefulWidget {
  const CreditosScreen({super.key});

  @override
  ConsumerState<CreditosScreen> createState() => _CreditosScreenState();
}

class _CreditosScreenState extends ConsumerState<CreditosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final asesor = ref.read(loginViewModelProvider).asesor;
      if (asesor != null) ref.read(creditoViewModelProvider.notifier).cargar(asesor.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(creditoViewModelProvider);
    final vm = ref.read(creditoViewModelProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Mis créditos', actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: () {
          final a = ref.read(loginViewModelProvider).asesor;
          if (a != null) vm.cargar(a.id);
        }),
      ]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/creditos/nuevo'),
        child: const Icon(Icons.add),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(CreditoState state) {
    if (state.status == CreditoStatus.loading) {
      return const LoadingSkeleton(itemCount: 4);
    }
    if (state.status == CreditoStatus.error) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(state.error ?? 'Error', style: const TextStyle(color: AppColors.danger)),
          const SizedBox(height: 12),
          FilledButton(onPressed: () {
            final a = ref.read(loginViewModelProvider).asesor;
            if (a != null) ref.read(creditoViewModelProvider.notifier).cargar(a.id);
          }, child: const Text('Reintentar')),
        ],
      ));
    }
    if (state.items.isEmpty) {
      return EmptyState(
        icon: Icons.credit_card_off,
        title: 'No tienes créditos registrados',
        subtitle: 'Crea una nueva solicitud de crédito para comenzar.',
        actionLabel: 'Nuevo crédito',
        onAction: () => context.push('/creditos/nuevo'),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        final a = ref.read(loginViewModelProvider).asesor;
        if (a != null) await ref.read(creditoViewModelProvider.notifier).cargar(a.id);
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
        itemCount: state.items.length,
        itemBuilder: (_, i) => _CreditoCard(
          item: state.items[i],
          onTap: () => context.push('/creditos/${state.items[i].id}'),
        ),
      ),
    );
  }
}

class _CreditoCard extends StatelessWidget {
  final CreditoItem item;
  final VoidCallback onTap;
  const _CreditoCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.background),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: _estadoColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_estadoIcon, color: _estadoColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.clienteNombre.isNotEmpty ? item.clienteNombre : 'Cliente',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text('S/ ${item.monto.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 14)),
                        const SizedBox(width: 8),
                        Text('· ${item.plazoMeses} meses',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                    if (item.score != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            Icon(Icons.trending_up, size: 12, color: _scoreColor),
                            const SizedBox(width: 4),
                            Text('Score: ${item.score}',
                                style: TextStyle(color: _scoreColor, fontSize: 11)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (item.pendienteSync)
                const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.sync, color: AppColors.warning, size: 18)),
              StatusBadge.estado(item.estado),
            ],
          ),
        ),
      ),
    );
  }

  Color get _estadoColor {
    switch (item.estado) {
      case 'EN_EVALUACION': return AppColors.info;
      case 'APROBADO':
      case 'DESEMBOLSADO': return AppColors.success;
      case 'RECHAZADO': return AppColors.danger;
      default: return AppColors.warning;
    }
  }

  IconData get _estadoIcon {
    switch (item.estado) {
      case 'EN_EVALUACION': return Icons.search;
      case 'APROBADO': return Icons.check_circle;
      case 'DESEMBOLSADO': return Icons.account_balance;
      case 'RECHAZADO': return Icons.cancel;
      default: return Icons.schedule;
    }
  }

  Color get _scoreColor => item.score != null && item.score! >= 70 ? AppColors.success : AppColors.warning;
}
