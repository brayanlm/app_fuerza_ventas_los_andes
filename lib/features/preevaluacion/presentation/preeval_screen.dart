import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/section_header.dart';
import '../data/preeval_repository.dart';
import 'preeval_viewmodel.dart';

class PreEvalScreen extends ConsumerStatefulWidget {
  const PreEvalScreen({super.key});
  @override
  ConsumerState<PreEvalScreen> createState() => _PreEvalScreenState();
}

class _PreEvalScreenState extends ConsumerState<PreEvalScreen> {
  final _doc = TextEditingController();
  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _ingresos = TextEditingController();
  final _destino = TextEditingController();
  String _tipoNegocio = 'Comercio';
  double _monto = 5000;
  DateTime? _fechaNac;
  int _antiguedadAnios = 1;
  int _antiguedadMeses = 0;

  @override
  void dispose() {
    _doc.dispose();
    _nombres.dispose();
    _apellidos.dispose();
    _ingresos.dispose();
    _destino.dispose();
    super.dispose();
  }

  int get _antiguedadTotalMeses => _antiguedadAnios * 12 + _antiguedadMeses;

  int? get _edad {
    if (_fechaNac == null) return null;
    final hoy = DateTime.now();
    var edad = hoy.year - _fechaNac!.year;
    if (hoy.month < _fechaNac!.month ||
        (hoy.month == _fechaNac!.month && hoy.day < _fechaNac!.day)) {
      edad--;
    }
    return edad;
  }

  Future<void> _elegirFechaNac() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: DateTime(hoy.year - 30, hoy.month, hoy.day),
      firstDate: DateTime(hoy.year - 75),
      lastDate: DateTime(hoy.year - 18, hoy.month, hoy.day),
      helpText: 'Fecha de nacimiento',
    );
    if (f != null) setState(() => _fechaNac = f);
  }

  void _evaluar() {
    if (_doc.text.trim().length != 8) {
      _aviso('El documento debe tener 8 dígitos.');
      return;
    }
    final edad = _edad;
    if (edad == null || edad < 18 || edad > 75) {
      _aviso('La edad del prospecto debe estar entre 18 y 75 años.');
      return;
    }
    if (_antiguedadTotalMeses < 6) {
      _aviso('El negocio debe tener una antigüedad mínima de 6 meses.');
      return;
    }
    ref.read(preEvalViewModelProvider.notifier).evaluar(
          documento: _doc.text.trim(),
          nombres: _nombres.text.trim(),
          apellidos: _apellidos.text.trim(),
          fechaNacimiento: _fechaNac?.toIso8601String().substring(0, 10),
          tipoNegocio: _tipoNegocio,
          antiguedadNegocioMeses: _antiguedadTotalMeses,
          ingresos: double.tryParse(_ingresos.text) ?? 0,
          montoSolicitado: _monto,
          destino: _destino.text.trim(),
        );
  }

  void _aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(preEvalViewModelProvider);
    return Scaffold(
      appBar: const GradientAppBar(title: 'Pre-evaluación'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionHeader(icon: Icons.person, title: 'Datos del cliente'),
          const SizedBox(height: 4),
          _card(
            children: [
              _campo(_doc, 'Documento (DNI)', numerico: true, max: 8),
              _campo(_nombres, 'Nombres'),
              _campo(_apellidos, 'Apellidos'),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.cake_outlined, size: 18),
                label: Text(_fechaNac == null
                    ? 'Fecha de nacimiento'
                    : '${Formatters.fecha(_fechaNac!)} (${_edad} años)'),
                onPressed: _elegirFechaNac,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionHeader(icon: Icons.store, title: 'Datos del negocio'),
          const SizedBox(height: 4),
          _card(
            children: [
              DropdownButtonFormField<String>(
                value: _tipoNegocio,
                decoration: const InputDecoration(labelText: 'Tipo de negocio'),
                items: const [
                  DropdownMenuItem(value: 'Comercio', child: Text('Comercio')),
                  DropdownMenuItem(value: 'Servicios', child: Text('Servicios')),
                  DropdownMenuItem(value: 'Produccion', child: Text('Producción')),
                  DropdownMenuItem(value: 'Agropecuario', child: Text('Agropecuario')),
                ],
                onChanged: (v) => setState(() => _tipoNegocio = v ?? 'Comercio'),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _antiguedadAnios,
                    decoration: const InputDecoration(labelText: 'Antigüedad (años)'),
                    items: List.generate(31, (i) => i)
                        .map((a) => DropdownMenuItem(value: a, child: Text('$a')))
                        .toList(),
                    onChanged: (v) => setState(() => _antiguedadAnios = v ?? 0),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _antiguedadMeses,
                    decoration: const InputDecoration(labelText: 'Meses'),
                    items: List.generate(12, (i) => i)
                        .map((m) => DropdownMenuItem(value: m, child: Text('$m')))
                        .toList(),
                    onChanged: (v) => setState(() => _antiguedadMeses = v ?? 0),
                  ),
                ),
              ]),
            ],
          ),
          const SizedBox(height: 16),
          const SectionHeader(icon: Icons.attach_money, title: 'Ingresos y crédito'),
          const SizedBox(height: 4),
          _card(
            children: [
              _campo(_ingresos, 'Ingresos mensuales (S/)', numerico: true),
              _campo(_destino, 'Destino del crédito'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Monto solicitado:', style: TextStyle(fontWeight: FontWeight.w600)),
                  Text(Formatters.soles(_monto), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                ],
              ),
              Slider(
                value: _monto,
                min: 500,
                max: 50000,
                divisions: 99,
                label: Formatters.soles(_monto),
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _monto = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: state.cargando ? null : _evaluar,
            icon: state.cargando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.fact_check),
            label: Text(state.cargando ? 'Evaluando...' : 'Pre-evaluar'),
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
            _ResultadoCard(r: state.resultado!, onIniciarSolicitud: () {
              if (_doc.text.trim().isEmpty) return;
              context.push('/solicitud', extra: {
                'datos': {
                  'numero_documento': _doc.text.trim(),
                  'nombres': _nombres.text.trim(),
                  'apellidos': _apellidos.text.trim(),
                  'telefono': '',
                  'tipo_negocio': _tipoNegocio,
                  'monto_solicitado': _monto.toStringAsFixed(2),
                },
              });
            }),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.background),
      ),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(children: children)),
    );
  }

  Widget _campo(TextEditingController c, String label, {bool numerico = false, int? max}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: TextField(
        controller: c,
        keyboardType: numerico ? TextInputType.number : TextInputType.text,
        inputFormatters: numerico ? [FilteringTextInputFormatter.digitsOnly] : null,
        maxLength: max,
        decoration: InputDecoration(labelText: label, counterText: ''),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}

class _ResultadoCard extends StatelessWidget {
  final ResultadoPreEval r;
  final VoidCallback? onIniciarSolicitud;
  const _ResultadoCard({required this.r, this.onIniciarSolicitud});

  (Color, IconData, String, String) get _data => switch (r.calificacion) {
        'APTO' => (AppColors.success, Icons.check_circle, 'APTO', 'Puede continuar la evaluación'),
        'NO_PROCEDE' => (AppColors.danger, Icons.cancel, 'NO PROCEDE', 'No cumple condiciones'),
        _ => (AppColors.warning, Icons.error_outline, 'REVISAR', 'Requiere análisis adicional'),
      };

  @override
  Widget build(BuildContext context) {
    final (color, icon, titulo, sub) = _data;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color, width: 1.5),
      ),
      color: color.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(titulo, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text('Puntaje ${r.puntaje}',
                      style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(sub, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 4),
            Text(r.motivo, style: const TextStyle(color: AppColors.textSecondary)),
            if (r.calificacion == 'APTO') ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: color),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Iniciar solicitud formal'),
                  onPressed: onIniciarSolicitud,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
