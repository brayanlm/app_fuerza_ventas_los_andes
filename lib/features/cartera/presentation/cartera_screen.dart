import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/sync/sync_nocturna.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../alertas/data/alertas_repository.dart';
import '../../auth/domain/asesor_model.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../domain/cartera_model.dart';
import 'cartera_viewmodel.dart';

class CarteraScreen extends ConsumerStatefulWidget {
  const CarteraScreen({super.key});

  @override
  ConsumerState<CarteraScreen> createState() => _CarteraScreenState();
}

class _CarteraScreenState extends ConsumerState<CarteraScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final asesor = ref.read(loginViewModelProvider).asesor;
      if (asesor != null) {
        ref.read(carteraViewModelProvider.notifier).cargar(asesor.id);
        SyncNocturna.programar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final asesor = ref.watch(loginViewModelProvider).asesor;
    final state = ref.watch(carteraViewModelProvider);
    final vm = ref.read(carteraViewModelProvider.notifier);

    ref.listen(connectivityStreamProvider, (prev, next) {
      final volvio = (prev?.value ?? true) == false && next.value == true;
      if (volvio) {
        vm.refrescar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Conexión recuperada — sincronizando...')));
      }
    });

    ref.listen(carteraViewModelProvider, (prev, next) {
      if (prev?.status != next.status &&
          next.status == CarteraStatus.ready &&
          !next.desdeCache) {
        ref.invalidate(ultimaSyncProvider);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(
        title: 'Mi cartera del día',
        actions: [
          Consumer(builder: (context, ref, _) {
            final n = ref.watch(alertasNoLeidasProvider).valueOrNull ?? 0;
            return IconButton(
              tooltip: 'Alertas',
              onPressed: () => context.push('/alertas'),
              icon: Badge(
                isLabelVisible: n > 0,
                label: Text('$n'),
                child: const Icon(Icons.notifications_outlined),
              ),
            );
          }),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: vm.refrescar,
          ),
        ],
      ),
      drawer: AppDrawer(asesor: asesor, rutaActual: '/cartera'),
      body: switch (state.status) {
        CarteraStatus.loading => const LoadingSkeleton(itemCount: 6),
        CarteraStatus.error => _buildError(vm),
        _ => _buildContent(state, vm, asesor),
      },
    );
  }

  Widget _buildError(CarteraViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            const Text('No se pudo cargar la cartera.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              onPressed: vm.refrescar,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(CarteraState state, CarteraViewModel vm, AsesorModel? asesor) {
    return Column(
      children: [
        if (state.desdeCache) const _OfflineBanner(),
        _Encabezado(state: state),
        _Filtros(state: state, onChanged: vm.cambiarFiltro),
        _BuscadorCartera(onChanged: vm.buscar),
        Expanded(child: _Lista(state: state)),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.warning.withValues(alpha: 0.2),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: const Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(child: Text('Modo offline — mostrando datos en caché',
              style: TextStyle(fontSize: 12, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final CarteraState state;
  const _Encabezado({required this.state});

  @override
  Widget build(BuildContext context) {
    final totalMonto = state.items.fold<double>(0, (s, e) => s + e.montoCredito);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.total} clientes · ${state.visitados} visitados · ${state.pendientes} pendientes',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Monto total: S/ ${totalMonto.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: state.progreso >= 0.5 ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(state.progreso * 100).round()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: state.progreso >= 0.5 ? AppColors.success : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          Consumer(builder: (context, ref, _) {
            final dt = ref.watch(ultimaSyncProvider).valueOrNull;
            if (dt == null) return const SizedBox(height: 8);
            final ahora = DateTime.now();
            final esHoy = dt.year == ahora.year && dt.month == ahora.month && dt.day == ahora.day;
            final hh = dt.hour.toString().padLeft(2, '0');
            final mm = dt.minute.toString().padLeft(2, '0');
            final cuando = esHoy ? 'hoy $hh:$mm' : '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} $hh:$mm';
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text('Última actualización: $cuando',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            );
          }),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: state.progreso,
              minHeight: 6,
              backgroundColor: AppColors.background,
              valueColor: AlwaysStoppedAnimation<Color>(
                state.progreso >= 0.5 ? AppColors.success : AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  final CarteraState state;
  final ValueChanged<FiltroCartera> onChanged;
  const _Filtros({required this.state, required this.onChanged});

  static const _labels = {
    FiltroCartera.todos: 'Todos',
    FiltroCartera.renovaciones: 'Renovaciones',
    FiltroCartera.nuevas: 'Nuevas',
    FiltroCartera.enMora: 'En mora',
    FiltroCartera.visitados: 'Visitados',
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: _labels.entries.map((e) {
          final sel = state.filtro == e.key;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(e.value, style: TextStyle(fontSize: 12, color: sel ? AppColors.primary : AppColors.textSecondary)),
              selected: sel,
              selectedColor: AppColors.primary.withValues(alpha: 0.12),
              checkmarkColor: AppColors.primary,
              backgroundColor: Colors.white,
              side: BorderSide(color: sel ? AppColors.primary : AppColors.background),
              onSelected: (_) => onChanged(e.key),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BuscadorCartera extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _BuscadorCartera({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Buscar por nombre, DNI o negocio...',
          hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        ),
      ),
    );
  }
}

class _Lista extends ConsumerWidget {
  final CarteraState state;
  const _Lista({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visibles = state.visibles;
    if (visibles.isEmpty) {
      return EmptyState(
        icon: Icons.person_off,
        title: state.query.isNotEmpty ? 'Sin resultados' : 'No hay clientes en tu cartera hoy',
        subtitle: state.query.isNotEmpty ? 'Prueba con otro término de búsqueda' : null,
      );
    }
    final vm = ref.read(carteraViewModelProvider.notifier);

    Widget tarjeta(CarteraItem item) => _ClienteCard(
      item: item,
      onTap: () => context.push('/ficha/${item.clienteId}', extra: item.id),
    );

    if (state.puedeReordenar) {
      return ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: visibles.length,
        onReorder: vm.reordenar,
        itemBuilder: (context, i) {
          final item = visibles[i];
          return ReorderableDragStartListener(
            key: ValueKey(item.id),
            index: i,
            child: tarjeta(item),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => vm.refrescar(),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: visibles.length,
        itemBuilder: (context, i) => tarjeta(visibles[i]),
      ),
    );
  }
}

class _ClienteCard extends StatelessWidget {
  final CarteraItem item;
  final VoidCallback onTap;
  const _ClienteCard({required this.item, required this.onTap});

  Color get _colorPrioridad {
    switch (item.prioridad.toLowerCase()) {
      case 'alta': return AppColors.prioridadAlta;
      case 'media': return AppColors.prioridadMedia;
      default: return AppColors.prioridadNormal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gestionLabel = switch (item.tipoGestion) {
      'NUEVA_SOLICITUD' => 'Nueva solicitud',
      'RECUPERACION_MORA' => 'Recuperación mora',
      'RENOVACION' => 'Renovación',
      'AMPLIACION' => 'Ampliación',
      'SEGUIMIENTO' => 'Seguimiento',
      'DESERTOR' => 'Desertor',
      _ => item.tipoGestion,
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: item.visitado ? AppColors.background : Colors.transparent),
      ),
      color: item.visitado ? AppColors.visitedTile : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _colorPrioridad,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(item.clienteNombre,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  )),
                            ),
                            if (item.visitado)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, color: AppColors.success, size: 12),
                                    SizedBox(width: 3),
                                    Text('Visitado',
                                        style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('DNI ${item.documento}',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  StatusBadge(
                    label: gestionLabel,
                    color: _gestionColor(item.tipoGestion),
                  ),
                  const Spacer(),
                  Text(
                    'S/ ${item.montoCredito.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 14),
                  ),
                ],
              ),
              if (item.tieneUbicacion) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 12, color: AppColors.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text('${item.lat?.toStringAsFixed(4)}, ${item.lng?.toStringAsFixed(4)}',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary.withValues(alpha: 0.6))),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _gestionColor(String tipo) {
    switch (tipo) {
      case 'NUEVA_SOLICITUD': return AppColors.nuevaSolicitud;
      case 'RENOVACION': return AppColors.renovacion;
      case 'AMPLIACION': return AppColors.ampliacion;
      case 'SEGUIMIENTO': return AppColors.seguimiento;
      case 'RECUPERACION_MORA': return AppColors.recuperacionMora;
      case 'DESERTOR': return AppColors.desertor;
      default: return AppColors.neutral;
    }
  }
}
