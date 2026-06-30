import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../../clientes/domain/cliente_model.dart';
import '../../clientes/data/clientes_repository.dart';
import '../domain/credito_model.dart';
import 'credito_viewmodel.dart';

class NuevoCreditoScreen extends ConsumerStatefulWidget {
  const NuevoCreditoScreen({super.key});

  @override
  ConsumerState<NuevoCreditoScreen> createState() => _NuevoCreditoScreenState();
}

class _NuevoCreditoScreenState extends ConsumerState<NuevoCreditoScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _clienteId;
  String? _clienteNombre;
  final _montoCtrl = TextEditingController();
  final _plazoCtrl = TextEditingController();
  final _ingresoCtrl = TextEditingController();
  final _destinoCtrl = TextEditingController();
  String _tipoCredito = 'LIBRE';

  @override
  void dispose() {
    _montoCtrl.dispose();
    _plazoCtrl.dispose();
    _ingresoCtrl.dispose();
    _destinoCtrl.dispose();
    super.dispose();
  }

  void _onCambio() {
    final monto = double.tryParse(_montoCtrl.text) ?? 0;
    final plazo = int.tryParse(_plazoCtrl.text) ?? 0;
    final ingreso = double.tryParse(_ingresoCtrl.text) ?? 0;
    if (monto > 0 && plazo > 0 && ingreso > 0) {
      ref.read(creditoViewModelProvider.notifier).preEvaluar(monto, plazo, ingreso);
    } else {
      ref.read(creditoViewModelProvider.notifier).limpiarPreEval();
    }
  }

  Future<void> _seleccionarCliente() async {
    final asesor = ref.read(loginViewModelProvider).asesor;
    if (asesor == null) return;
    final repo = ref.read(clientesRepositoryProvider);
    final clientes = await repo.listar(asesor.id);

    if (!context.mounted) return;
    final seleccionado = await showDialog<Cliente>(
      context: context,
      builder: (_) => _ClientePicker(clientes: clientes),
    );
    if (seleccionado != null) {
      setState(() {
        _clienteId = seleccionado.id;
        _clienteNombre = seleccionado.nombre;
        _ingresoCtrl.text = seleccionado.ingresoMensual.toStringAsFixed(2);
      });
    }
  }

  Future<void> _enviar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_clienteId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un cliente.'), backgroundColor: AppColors.danger));
      return;
    }

    final body = {
      'cliente_id': _clienteId!,
      'monto': double.parse(_montoCtrl.text),
      'plazo_meses': int.parse(_plazoCtrl.text),
      'ingreso_cliente': double.parse(_ingresoCtrl.text),
      'destino': _destinoCtrl.text.isNotEmpty ? _destinoCtrl.text : _tipoCredito,
    };

    final ok = await ref.read(creditoViewModelProvider.notifier).solicitar(body);
    if (!context.mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solicitud creada correctamente.'), backgroundColor: AppColors.success));
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(creditoViewModelProvider).error ?? 'Error al crear.'),
            backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(creditoViewModelProvider);
    final saving = state.status == CreditoStatus.saving;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Nuevo credito'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: _seleccionarCliente,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Cliente', hintText: 'Toca para seleccionar'),
                  child: Text(_clienteNombre ?? 'Seleccionar cliente...'),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _tipoCredito,
                decoration: const InputDecoration(labelText: 'Tipo de credito'),
                items: const [
                  DropdownMenuItem(value: 'LIBRE', child: Text('Libre disponibilidad')),
                  DropdownMenuItem(value: 'VEHICULAR', child: Text('Vehicular')),
                  DropdownMenuItem(value: 'HIPOTECARIO', child: Text('Hipotecario')),
                ],
                onChanged: (v) => setState(() => _tipoCredito = v ?? 'LIBRE'),
              ),
              const SizedBox(height: 16),
              _field('Monto solicitado (S/)', _montoCtrl, hint: '0.00', keyboardType: TextInputType.number, onChange: _onCambio),
              _field('Plazo (meses)', _plazoCtrl, hint: '12', keyboardType: TextInputType.number, onChange: _onCambio),
              _field('Ingreso mensual (S/)', _ingresoCtrl, hint: '0.00', keyboardType: TextInputType.number, onChange: _onCambio),
              _field('Destino', _destinoCtrl, hint: 'Ej: Capital de trabajo', required: false),

              if (state.preEval != null) _PreEvalCard(resultado: state.preEval!),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving ? null : _enviar,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Solicitar credito', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {String? hint, TextInputType? keyboardType, bool required = true, VoidCallback? onChange}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl, decoration: InputDecoration(labelText: label, hintText: hint),
        keyboardType: keyboardType,
        onChanged: (_) => onChange?.call(),
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? '$label es requerido' : null : null,
      ),
    );
  }
}

class _PreEvalCard extends StatelessWidget {
  final PreEvaluacionResult resultado;
  const _PreEvalCard({required this.resultado});

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (resultado.riesgo) {
      'bajo' => (AppColors.success, Icons.check_circle),
      'medio' => (AppColors.warning, Icons.warning),
      _ => (AppColors.danger, Icons.cancel),
    };
    final label = switch (resultado.riesgo) {
      'bajo' => 'Apto',
      'medio' => 'Riesgo medio',
      _ => 'Alto riesgo',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 10),
            Text('Pre-evaluacion: $label',
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
          ]),
          const SizedBox(height: 12),
          _row('Cuota estimada', 'S/ ${resultado.cuotaEstimada.toStringAsFixed(2)}'),
          _row('Ratio cuota/ingreso', '${(resultado.ratioCuotaIngreso * 100).toStringAsFixed(1)}%'),
          _row('Score', '${resultado.score}/100'),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );
}

class _ClientePicker extends StatefulWidget {
  final List<Cliente> clientes;
  const _ClientePicker({required this.clientes});

  @override
  State<_ClientePicker> createState() => _ClientePickerState();
}

class _ClientePickerState extends State<_ClientePicker> {
  late List<Cliente> _filtered;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filtered = widget.clientes;
    _searchCtrl.addListener(() {
      setState(() {
        final q = _searchCtrl.text.toLowerCase();
        _filtered = widget.clientes.where((c) =>
          c.nombre.toLowerCase().contains(q) || c.dni.contains(q)).toList();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seleccionar cliente'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Buscar...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(child: Text('Sin resultados'))
                  : ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text(_filtered[i].nombre),
                        subtitle: Text('DNI: ${_filtered[i].dni}'),
                        onTap: () => Navigator.pop(context, _filtered[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
