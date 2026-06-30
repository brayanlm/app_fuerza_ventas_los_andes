import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/app.dart';
import 'core/notificaciones/notificacion_service.dart';
import 'core/sync/sync_nocturna.dart';
import 'features/auth/presentation/login_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'es_PE';
  await initializeDateFormatting('es_PE');

  try {
    await NotificacionService.init();
  } catch (_) {/* notificaciones opcionales */}

  try {
    await SyncNocturna.init(); // enlaza el background de WorkManager (HU-05)
  } catch (_) {/* background opcional */}

  final container = ProviderContainer();
  // Restaura sesion persistente (token + asesor) antes de pintar (RF-03).
  try {
    await container.read(loginViewModelProvider.notifier).restaurarSesion();
  } catch (_) {/* sin sesion previa */}

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const App(),
    ),
  );
}
