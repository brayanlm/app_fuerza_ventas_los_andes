import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_repository.dart';
import '../../clientes/data/clientes_repository.dart';
import '../../creditos/data/creditos_repository.dart';
import '../../../core/network/sync_service.dart';
import '../domain/dashboard_model.dart';

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  final asesor = await ref.watch(authRepositoryProvider).sesionActual();
  final asesorId = asesor?.id ?? '';
  final clientesRepo = ref.watch(clientesRepositoryProvider);
  final creditosRepo = ref.watch(creditosLocalRepositoryProvider);
  final syncPend = ref.watch(syncServiceProvider);

  final totalClientes = await clientesRepo.contar(asesorId);
  final items = await creditosRepo.listar(asesorId);
  final activos = items.where((c) => c.estado == 'DESEMBOLSADO').length;
  final aprobados = items.where((c) => c.estado == 'APROBADO' || c.estado == 'DESEMBOLSADO').length;
  final pendientes = items.where((c) => c.estado == 'PENDIENTE' || c.estado == 'EN_EVALUACION').length;
  final rechazados = items.where((c) => c.estado == 'RECHAZADO').length;
  final syncCount = await syncPend.pendientes();

  return DashboardData(
    totalClientes: totalClientes,
    creditosActivos: activos,
    creditosAprobados: aprobados,
    creditosPendientes: pendientes,
    creditosRechazados: rechazados,
    pendientesSync: syncCount,
  );
});
