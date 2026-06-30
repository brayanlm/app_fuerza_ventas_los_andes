import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/storage/local_db.dart';
import '../../features/auth/domain/asesor_model.dart';
import '../../features/auth/presentation/login_viewmodel.dart';
import '../../features/solicitud/data/solicitud_local_datasource.dart';


class AppDrawer extends ConsumerWidget {
  final AsesorModel? asesor;
  final String rutaActual;

  const AppDrawer({super.key, this.asesor, this.rutaActual = ''});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = asesor?.perfil ?? PerfilAsesor.operador;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            _DrawerHeader(asesor: asesor),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _Seccion(titulo: 'Principal', items: [
                    _Item(Icons.dashboard, 'Inicio', '/inicio', rutaActual),
                    _Item(Icons.list_alt, 'Cartera', '/cartera', rutaActual),
                    _Item(Icons.map, 'Ruta', '/ruta', rutaActual),
                    _Item(Icons.notifications, 'Alertas', '/alertas', rutaActual),
                  ]),
                  _Seccion(titulo: 'Créditos', items: [
                    _Item(Icons.add_card, 'Nuevo crédito', '/creditos/nuevo', rutaActual),
                    _Item(Icons.credit_card, 'Mis créditos', '/creditos', rutaActual),
                    _Item(Icons.assignment, 'Solicitud', '/solicitud', rutaActual),
                    _Item(Icons.calculate, 'Simulador', '/simulador', rutaActual),
                  ]),
                  _Seccion(titulo: 'Evaluación', items: [
                    _Item(Icons.person, 'Ficha cliente', '/ficha', rutaActual),
                    _Item(Icons.fact_check, 'Pre-evaluación', '/preevaluacion', rutaActual),
                    _Item(Icons.credit_score, 'Consulta buró', '/buro', rutaActual),
                  ]),
                  _Seccion(titulo: 'Gestión', items: [
                    _Item(Icons.person_off, 'Cliente desertor', '/desertor', rutaActual),
                    _Item(Icons.campaign, 'Campañas', '/campanas', rutaActual),
                    _Item(Icons.camera_alt, 'Documentos', '/documentos', rutaActual),
                    _Item(Icons.attach_money, 'Cobranza', '/cobranza', rutaActual),
                  ]),
                  _Seccion(titulo: 'Seguimiento', items: [
                    _Item(Icons.history, 'Mis solicitudes', '/historial', rutaActual),
                    _Item(Icons.dashboard, 'Estado solicitudes', '/estado', rutaActual),
                  ]),
                  if (perfil.puedeSupervisar)
                    _Seccion(titulo: 'Supervisión', items: [
                      _Item(Icons.bar_chart, 'Reportes', '/reportes', rutaActual),
                    ]),
                  _Seccion(titulo: 'Sistema', items: [
                    _Item(Icons.sync, 'Sincronización', '/sync', rutaActual),
                  ]),
                ],
              ),
            ),
            _Footer(asesor: asesor),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  final AsesorModel? asesor;
  const _DrawerHeader({this.asesor});

  String get _iniciales {
    if (asesor == null) return '?';
    final partes = asesor!.nombreCompleto.split(' ');
    final ini = partes.where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    return ini.isEmpty ? '?' : ini;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppColors.brandGradient,
      )),
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white24,
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  child: Text(_iniciales,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      )),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asesor?.nombreCompleto ?? 'Asesor',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      asesor?.perfil.label ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: Colors.greenAccent),
                    SizedBox(width: 4),
                    Text('En línea', style: TextStyle(color: Colors.white, fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
          if (asesor?.codigoEmpleado != null) ...[
            const SizedBox(height: 8),
            Text(
              'Código: ${asesor!.codigoEmpleado}',
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  final String titulo;
  final List<_Item> items;
  const _Seccion({required this.titulo, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(titulo,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5)),
        ),
        ...items,
      ],
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final String ruta;
  final String rutaActual;
  const _Item(this.icon, this.label, this.ruta, this.rutaActual);

  bool get _activo {
    if (ruta == '/inicio') return rutaActual == ruta || rutaActual == '/';
    return rutaActual.startsWith(ruta);
  }

  @override
  Widget build(BuildContext context) {
    final activo = _activo;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: activo ? AppColors.primary.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: activo ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: activo ? AppColors.primary : AppColors.textSecondary),
        ),
        title: Text(label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: activo ? FontWeight.w600 : FontWeight.normal,
              color: activo ? AppColors.primary : AppColors.textPrimary,
            )),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onTap: () {
          Navigator.pop(context);
          if (context.mounted) context.push(ruta);
        },
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  final AsesorModel? asesor;
  const _Footer({this.asesor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.background)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => _cerrarSesion(context, ref, asesor),
                icon: const Icon(Icons.logout, color: AppColors.danger, size: 18),
                label: const Text('Cerrar sesión',
                    style: TextStyle(color: AppColors.danger)),
              ),
            ),
            Text('v0.1.0', style: TextStyle(fontSize: 10, color: AppColors.textSecondary.withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }

  Future<void> _cerrarSesion(BuildContext context, WidgetRef ref, AsesorModel? asesor) async {
    var pendientes = 0;
    try {
      pendientes = await LocalDb.instance.contarPendientesSync();
      if (asesor != null) {
        final borradores = await SolicitudLocalDataSource().listar(asesor.id);
        pendientes += borradores.length;
      }
    } catch (_) {}

    if (!context.mounted) return;
    if (pendientes > 0) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cerrar sesión'),
          content: Text('Tienes $pendientes elemento(s) sin sincronizar. ¿Cerrar de todas formas?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cerrar')),
          ],
        ),
      );
      if (confirmar != true) return;
    }
    await LocalDb.instance.limpiarCacheSesion();
    await ref.read(loginViewModelProvider.notifier).logout();
    if (context.mounted) context.go('/login');
  }
}
