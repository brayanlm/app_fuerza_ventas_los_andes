import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/sync_service.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../auth/domain/asesor_model.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../domain/dashboard_model.dart';
import 'dashboard_viewmodel.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asesor = ref.watch(loginViewModelProvider).asesor;
    final kpis = ref.watch(dashboardProvider);
    final syncPend = ref.watch(syncPendientesProvider).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(
        title: 'Inicio',
        actions: [
          if (syncPend > 0)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                icon: Badge(
                  isLabelVisible: true,
                  label: Text('$syncPend'),
                  child: const Icon(Icons.sync),
                ),
                onPressed: () => context.push('/sync'),
              ),
            ),
        ],
      ),
      drawer: AppDrawer(asesor: asesor, rutaActual: '/inicio'),
      body: kpis.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error al cargar dashboard')),
        data: (data) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(dashboardProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Header(asesor: asesor),
              const SizedBox(height: 20),
              _KpiGrid(data: data),
              if (data.pendientesSync > 0) ...[
                const SizedBox(height: 16),
                _SyncBanner(pendientes: data.pendientesSync),
              ],
              const SizedBox(height: 20),
              _QuickActions(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final AsesorModel? asesor;
  const _Header({this.asesor});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.brandGradient),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white24,
            child: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: AppColors.primary, size: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bienvenido,',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text(asesor?.nombreCompleto ?? 'Asesor',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(asesor?.perfil.label ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final DashboardData data;
  const _KpiGrid({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: MetricCard(
              icon: Icons.people, label: 'Clientes', value: '${data.totalClientes}',
              color: AppColors.info,
            )),
            const SizedBox(width: 12),
            Expanded(child: MetricCard(
              icon: Icons.thumb_up, label: 'Aprobados', value: '${data.creditosAprobados}',
              color: AppColors.success,
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: MetricCard(
              icon: Icons.pending, label: 'Pendientes', value: '${data.creditosPendientes}',
              color: AppColors.warning,
            )),
            const SizedBox(width: 12),
            Expanded(child: MetricCard(
              icon: Icons.cancel, label: 'Rechazados', value: '${data.creditosRechazados}',
              color: AppColors.danger,
            )),
          ],
        ),
      ],
    );
  }
}

class _SyncBanner extends StatelessWidget {
  final int pendientes;
  const _SyncBanner({required this.pendientes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.sync, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(child: Text('$pendientes elemento(s) pendientes de sincronizar',
              style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600))),
          TextButton(onPressed: () => context.push('/sync'), child: const Text('Sincronizar')),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Acciones rápidas',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _ActionBtn(
              icon: Icons.person_add, label: 'Nuevo cliente',
              color: AppColors.info, onTap: () => context.push('/clientes/nuevo'),
            )),
            const SizedBox(width: 12),
            Expanded(child: _ActionBtn(
              icon: Icons.add_card, label: 'Nuevo crédito',
              color: AppColors.primary, onTap: () => context.push('/creditos/nuevo'),
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _ActionBtn(
              icon: Icons.people, label: 'Mis clientes',
              color: AppColors.success, onTap: () => context.push('/clientes'),
            )),
            const SizedBox(width: 12),
            Expanded(child: _ActionBtn(
              icon: Icons.credit_card, label: 'Mis créditos',
              color: AppColors.secondary, onTap: () => context.push('/creditos'),
            )),
          ],
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.background),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
