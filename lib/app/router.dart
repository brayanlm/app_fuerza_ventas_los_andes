import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/alertas/presentation/alertas_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/login_viewmodel.dart';
import '../features/buro/presentation/buro_screen.dart';
import '../features/campanas/presentation/campanas_screen.dart';
import '../features/cartera/presentation/cartera_screen.dart';
import '../features/clientes/presentation/clientes_screen.dart';
import '../features/clientes/presentation/nuevo_cliente_screen.dart';
import '../features/cobranza/presentation/cobranza_screen.dart';
import '../features/creditos/presentation/credito_screen.dart';
import '../features/creditos/presentation/credito_detalle_screen.dart';
import '../features/creditos/presentation/nuevo_credito_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/documentos/presentation/documentos_screen.dart';
import '../features/estado_solicitudes/presentation/estado_screen.dart';
import '../features/ficha_cliente/presentation/ficha_screen.dart';
import '../features/preevaluacion/presentation/desertor_screen.dart';
import '../features/preevaluacion/presentation/preeval_screen.dart';
import '../features/reportes/presentation/reportes_screen.dart';
import '../features/ruta/presentation/ruta_screen.dart';
import '../features/solicitud/presentation/borradores_screen.dart';
import '../features/solicitud/presentation/historial_screen.dart';
import '../features/solicitud/presentation/simulador_screen.dart';
import '../features/solicitud/presentation/solicitud_screen.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/sync/presentation/sync_screen.dart';
import '../features/transmision/presentation/transmision_screen.dart';
import '../shared/widgets/gradient_app_bar.dart';
import '../core/constants/app_colors.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;
      final autenticado =
          ref.read(loginViewModelProvider).status == AuthStatus.authenticated;
      final enLogin = loc == '/login';
      if (!autenticado && !enLogin) return '/login';
      if (autenticado && enLogin) return '/inicio';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/inicio', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/cartera', builder: (_, __) => const CarteraScreen()),
      GoRoute(path: '/clientes', builder: (_, __) => const ClientesScreen()),
      GoRoute(path: '/clientes/nuevo', builder: (_, __) => const NuevoClienteScreen()),
      GoRoute(path: '/creditos', builder: (_, __) => const CreditosScreen()),
      GoRoute(path: '/creditos/nuevo', builder: (_, __) => const NuevoCreditoScreen()),
      GoRoute(path: '/creditos/:id', builder: (_, state) =>
          CreditoDetalleScreen(creditoId: state.pathParameters['id']!)),
      GoRoute(path: '/historial', builder: (_, __) => const HistorialScreen()),
      GoRoute(path: '/sync', builder: (_, __) => const SyncScreen()),
      GoRoute(path: '/ruta', builder: (_, __) => const RutaScreen()),
      GoRoute(path: '/alertas', builder: (_, __) => const AlertasScreen()),
      GoRoute(path: '/campanas', builder: (_, __) => const CampanasScreen()),
      GoRoute(path: '/ficha', builder: (context, __) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: const GradientAppBar(title: 'Ficha del cliente'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_search, size: 72, color: AppColors.textSecondary.withValues(alpha: 0.4)),
                const SizedBox(height: 16),
                const Text('Selecciona un cliente desde Cartera\npara ver su ficha completa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  icon: const Icon(Icons.list_alt),
                  label: const Text('Ir a cartera'),
                  onPressed: () => context.go('/cartera'),
                ),
              ],
            ),
          ),
        ),
      )),
      GoRoute(path: '/ficha/:clienteId', builder: (_, state) =>
          FichaScreen(clienteId: state.pathParameters['clienteId']!, carteraId: state.extra as String?)),
      GoRoute(path: '/solicitud', builder: (_, state) =>
          SolicitudScreen(args: state.extra as Map<String, dynamic>?)),
      GoRoute(path: '/borradores', builder: (_, __) => const BorradoresScreen()),
      GoRoute(path: '/simulador', builder: (_, __) => const SimuladorScreen()),
      GoRoute(path: '/transmision', builder: (_, state) =>
          TransmisionScreen(datos: state.extra as Map<String, dynamic>)),
      GoRoute(path: '/documentos', builder: (_, __) => const DocumentosScreen()),
      GoRoute(path: '/buro', builder: (_, __) => const BuroScreen()),
      GoRoute(path: '/preevaluacion', builder: (_, __) => const PreEvalScreen()),
      GoRoute(path: '/desertor', builder: (_, __) => const DesertorScreen()),
      GoRoute(path: '/estado', builder: (_, __) => const EstadoScreen()),
      GoRoute(path: '/cobranza', builder: (_, __) => const CobranzaScreen()),
      GoRoute(path: '/reportes', builder: (_, __) => const ReportesScreen()),
    ],
  );
});
