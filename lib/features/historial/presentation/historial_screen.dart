import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../data/historial_repository.dart';
import '../domain/actividad_model.dart';

final historialProvider = FutureProvider.autoDispose<List<Actividad>>((ref) async {
  final asesor = ref.watch(loginViewModelProvider).asesor;
  if (asesor == null) return [];
  return ref.watch(historialRepositoryProvider).listar(asesor.id);
});

class HistorialScreen extends ConsumerWidget {
  const HistorialScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historial = ref.watch(historialProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Historial de actividad'),
      body: historial.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error al cargar historial')),
        data: (items) => items.isEmpty
            ? const Center(child: Text('Sin actividad registrada.', style: TextStyle(color: AppColors.textSecondary)))
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(historialProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final a = items[i];
                    final (IconData icon, Color color) = switch (a.tipo) {
                      'cliente' => (Icons.person_add, AppColors.info),
                      'credito' => (Icons.credit_card, AppColors.primary),
                      _ => (Icons.info, AppColors.textSecondary),
                    };
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.12),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        title: Text(a.descripcion, style: const TextStyle(fontSize: 13)),
                        subtitle: Text(_formatDate(a.timestamp), style: const TextStyle(fontSize: 11)),
                        trailing: a.sincronizado
                            ? const Icon(Icons.cloud_done, size: 18, color: AppColors.success)
                            : const Icon(Icons.cloud_off, size: 18, color: AppColors.warning),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} $h:$m';
    } catch (_) {
      return iso;
    }
  }
}
