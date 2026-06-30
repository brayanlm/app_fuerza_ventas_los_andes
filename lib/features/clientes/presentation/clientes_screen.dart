import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../domain/cliente_model.dart';
import 'clientes_viewmodel.dart';

class ClientesScreen extends ConsumerStatefulWidget {
  const ClientesScreen({super.key});

  @override
  ConsumerState<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends ConsumerState<ClientesScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final asesor = ref.read(loginViewModelProvider).asesor;
      if (asesor != null) ref.read(clientesViewModelProvider.notifier).cargar(asesor.id);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(clientesViewModelProvider);
    final vm = ref.read(clientesViewModelProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Mis clientes', actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: () {
          final a = ref.read(loginViewModelProvider).asesor;
          if (a != null) vm.cargar(a.id);
        }),
      ]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/clientes/nuevo'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o DNI...',
                hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () {
                        _searchCtrl.clear();
                        vm.buscar('');
                      })
                    : null,
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              ),
              onChanged: vm.buscar,
            ),
          ),
          Expanded(child: _buildList(state)),
        ],
      ),
    );
  }

  Widget _buildList(ClientesState state) {
    if (state.status == ClientesStatus.loading) {
      return const LoadingSkeleton(itemCount: 5);
    }
    if (state.status == ClientesStatus.error) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(state.error ?? 'Error', style: const TextStyle(color: AppColors.danger)),
          const SizedBox(height: 12),
          FilledButton(onPressed: () {
            final a = ref.read(loginViewModelProvider).asesor;
            if (a != null) ref.read(clientesViewModelProvider.notifier).cargar(a.id);
          }, child: const Text('Reintentar')),
        ],
      ));
    }
    if (state.filtered.isEmpty) {
      return EmptyState(
        icon: state.query.isEmpty ? Icons.people_outline : Icons.search_off,
        title: state.query.isEmpty ? 'No tienes clientes registrados.' : 'Sin resultados para "${state.query}"',
        actionLabel: state.query.isEmpty ? 'Registrar cliente' : null,
        onAction: state.query.isEmpty ? () => context.push('/clientes/nuevo') : null,
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        final a = ref.read(loginViewModelProvider).asesor;
        if (a != null) await ref.read(clientesViewModelProvider.notifier).cargar(a.id);
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: state.filtered.length,
        itemBuilder: (_, i) => _ClienteCard(cliente: state.filtered[i]),
      ),
    );
  }
}

class _ClienteCard extends StatelessWidget {
  final Cliente cliente;
  const _ClienteCard({required this.cliente});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.background),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              child: Text(cliente.nombre.isNotEmpty ? cliente.nombre[0].toUpperCase() : '?',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cliente.nombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.badge, size: 12, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                      const SizedBox(width: 4),
                      Text('DNI: ${cliente.dni}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                  if (cliente.direccion.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 12, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(cliente.direccion, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (cliente.pendienteSync)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.sync, color: AppColors.warning, size: 16),
              ),
          ],
        ),
      ),
    );
  }
}
