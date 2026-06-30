import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/sync_service.dart';
import '../../../core/network/network_monitor.dart';
import '../../../shared/widgets/gradient_app_bar.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityStreamProvider).valueOrNull ?? true;
    final pendientes = ref.watch(syncPendientesProvider).valueOrNull ?? 0;
    final itemsAsync = ref.watch(_syncItemsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Sincronizacion'),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error al cargar')),
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: online ? AppColors.success.withValues(alpha: 0.3) : AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Icon(online ? Icons.cloud_done : Icons.cloud_off,
                    color: online ? AppColors.success : AppColors.danger, size: 32),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(online ? 'Conectado' : 'Sin conexion',
                        style: TextStyle(fontWeight: FontWeight.bold, color: online ? AppColors.success : AppColors.danger)),
                    Text('$pendientes elemento(s) pendientes', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                )),
                if (!online)
                  const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: pendientes == 0 || !online ? null : () async {
                final s = ref.read(syncServiceProvider);
                final ok = await s.sincronizar();
                ref.invalidate(syncPendientesProvider);
                ref.invalidate(_syncItemsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$ok elemento(s) sincronizados.'),
                        backgroundColor: AppColors.success));
                }
              },
              icon: const Icon(Icons.sync),
              label: Text(pendientes == 0 ? 'Todo sincronizado' : 'Sincronizar ahora ($pendientes)'),
            ),
            if (items.isEmpty) ...[
              const SizedBox(height: 32),
              const Center(child: Text('No hay elementos en cola.', style: TextStyle(color: AppColors.textSecondary))),
            ] else ...[
              const SizedBox(height: 16),
              const Text('Cola de sincronizacion', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...items.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: Icon(_iconFor(item.tipo), color: AppColors.primary, size: 20),
                  title: Text('${item.tipo} - ${item.accion}', style: const TextStyle(fontSize: 13)),
                  subtitle: item.error != null
                      ? Text(item.error!, style: const TextStyle(color: AppColors.danger, fontSize: 11), maxLines: 1)
                      : Text('Intento ${item.intentos + 1}', style: const TextStyle(fontSize: 11)),
                  trailing: item.error != null
                      ? const Icon(Icons.error, color: AppColors.danger, size: 18)
                      : const Icon(Icons.hourglass_empty, color: AppColors.warning, size: 18),
                ),
              )),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String tipo) {
    switch (tipo) {
      case 'cliente': return Icons.person;
      case 'credito': return Icons.credit_card;
      default: return Icons.info;
    }
  }
}

final _syncItemsProvider = FutureProvider.autoDispose<List<SyncItem>>((ref) async {
  return ref.watch(syncServiceProvider).listar();
});
