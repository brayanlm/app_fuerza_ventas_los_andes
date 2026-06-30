import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import 'credito_viewmodel.dart';

class CreditoDetalleScreen extends ConsumerWidget {
  final String creditoId;
  const CreditoDetalleScreen({super.key, required this.creditoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(creditoViewModelProvider);
    final credito = state.items.where((c) => c.id == creditoId).firstOrNull;

    if (credito == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Credito no encontrado')),
        body: const Center(child: Text('El credito no existe')),
      );
    }

    final (Color color, IconData icon) = switch (credito.estado) {
      'EN_EVALUACION' => (AppColors.info, Icons.search),
      'APROBADO' => (AppColors.success, Icons.check_circle),
      'DESEMBOLSADO' => (AppColors.success, Icons.account_balance),
      'RECHAZADO' => (AppColors.danger, Icons.cancel),
      _ => (AppColors.warning, Icons.schedule),
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Detalle del credito'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 48),
                const SizedBox(height: 8),
                Text(credito.estadoLabel, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
                if (credito.score != null) ...[
                  const SizedBox(height: 4),
                  Text('Score: ${credito.score}/100', style: const TextStyle(color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _seccion('Informacion general', [
            _item('Cliente', credito.clienteNombre),
            _item('Monto', 'S/ ${credito.monto.toStringAsFixed(2)}'),
            _item('Plazo', '${credito.plazoMeses} meses'),
            _item('Tipo', credito.tipoCredito ?? '—'),
            _item('Destino', credito.destino ?? '—'),
          ]),
          const SizedBox(height: 12),
          _seccion('Evaluacion', [
            _item('Ingreso mensual', credito.ingresoCliente != null ? 'S/ ${credito.ingresoCliente!.toStringAsFixed(2)}' : '—'),
            _item('Cuota estimada', credito.cuotaEstimada != null ? 'S/ ${credito.cuotaEstimada!.toStringAsFixed(2)}' : '—'),
            _item('Ratio cuota/ingreso', credito.ratioCuotaIngreso != null ? '${(credito.ratioCuotaIngreso! * 100).toStringAsFixed(1)}%' : '—'),
          ]),
          if (credito.motivoRechazo != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Motivo de rechazo',
                      style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(credito.motivoRechazo ?? '', style: const TextStyle(color: AppColors.danger)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _seccion(String titulo, List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white, borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
        const Divider(),
        ...children,
      ],
    ),
  );

  Widget _item(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );
}
