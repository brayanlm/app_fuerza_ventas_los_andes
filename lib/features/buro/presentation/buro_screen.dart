import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/semaforo_riesgo.dart';
import '../../../shared/widgets/signature_pad.dart';
import '../data/buro_repository.dart';
import 'buro_viewmodel.dart';

class BuroScreen extends ConsumerStatefulWidget {
  const BuroScreen({super.key});
  @override
  ConsumerState<BuroScreen> createState() => _BuroScreenState();
}

class _BuroScreenState extends ConsumerState<BuroScreen> {
  final _dni = TextEditingController();
  final _firma = SignatureController();
  bool _consiente = false;

  @override
  void initState() {
    super.initState();
    _firma.addListener(_onFirma);
  }

  void _onFirma() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _firma.removeListener(_onFirma);
    _firma.dispose();
    _dni.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(buroViewModelProvider);
    return Scaffold(
      appBar: const GradientAppBar(title: 'Consulta de buró'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionHeader(icon: Icons.search, title: 'Consulta en centrales de riesgo'),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppColors.background),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _dni,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'DNI del cliente',
                      counterText: '',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: _consiente ? AppColors.success : AppColors.background),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Consentimiento del cliente',
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: _consiente,
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'El cliente autoriza la consulta en centrales de riesgo (Ley 29733 de Protección de Datos Personales).',
                      style: TextStyle(fontSize: 13),
                    ),
                    onChanged: (v) => setState(() => _consiente = v ?? false),
                  ),
                  if (_consiente) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: AppColors.info),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Firma del cliente autorizando la consulta:',
                                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SignaturePad(controller: _firma, height: 130),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: (!_consiente || _firma.isEmpty || state.cargando || _dni.text.trim().length != 8)
                ? null
                : () => ref.read(buroViewModelProvider.notifier).consultar(_dni.text.trim()),
            icon: state.cargando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.search),
            label: Text(state.cargando ? 'Consultando...' : 'Consultar buró'),
          ),
          if (!_consiente || _firma.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber, size: 16, color: AppColors.warning),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Se requiere el consentimiento y la firma del cliente para consultar (Ley 29733).',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: AppColors.danger, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(state.error!, style: const TextStyle(color: AppColors.danger))),
                  ],
                ),
              ),
            ),
          if (state.resultado != null) ...[
            const SizedBox(height: 16),
            _ResultadoBuroCard(r: state.resultado!),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ResultadoBuroCard extends StatelessWidget {
  final ResultadoBuro r;
  const _ResultadoBuroCard({required this.r});

  @override
  Widget build(BuildContext context) {
    if (r.enListaNegra) {
      return Card(
        color: AppColors.danger.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.danger),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.block, color: AppColors.danger, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Cliente bloqueado',
                        style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(r.motivoBloqueo ?? 'Aparece en lista de restricción.'),
              ),
              const SizedBox(height: 6),
              const Text('No es posible iniciar la solicitud para este cliente.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.background),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SemaforoRiesgo(calificacionSbs: r.calificacionSbs),
            const Divider(height: 20),
            _fila('Entidades con deuda', '${r.entidadesConDeuda}', Icons.account_balance),
            const SizedBox(height: 4),
            _fila('Deuda total', Formatters.soles(r.deudaTotal), Icons.credit_card),
            const SizedBox(height: 4),
            _fila('Mayor deuda', Formatters.soles(r.mayorDeuda), Icons.trending_up),
            const SizedBox(height: 4),
            _fila('Días mayor mora', '${r.diasMayorMora} d', Icons.schedule),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.background),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.notes, size: 16, color: AppColors.textSecondary.withValues(alpha: 0.6)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.interpretacion, style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String k, String v, IconData icon) => Row(
    children: [
      Icon(icon, size: 16, color: AppColors.textSecondary.withValues(alpha: 0.5)),
      const SizedBox(width: 8),
      Text('$k: ', style: const TextStyle(color: AppColors.textSecondary)),
      Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
    ],
  );
}
