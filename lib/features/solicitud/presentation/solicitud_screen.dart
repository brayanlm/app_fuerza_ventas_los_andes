import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/utils/simulador.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/signature_pad.dart';
import '../../../shared/widgets/stepper_solicitud.dart';
import '../../auth/presentation/login_viewmodel.dart';
import 'solicitud_viewmodel.dart';

class SolicitudScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? args;
  const SolicitudScreen({super.key, this.args});
  @override
  ConsumerState<SolicitudScreen> createState() => _SolicitudScreenState();
}

class _SolicitudScreenState extends ConsumerState<SolicitudScreen> {
  int _paso = 0;
  String? _borradorId;

  final _doc = TextEditingController();
  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _telefono = TextEditingController();
  final _ruc = TextEditingController();
  String _estadoCivil = 'Soltero';
  String _gradoInstruccion = 'Secundaria';
  final _conyugeNombre = TextEditingController();
  final _conyugeDoc = TextEditingController();
  String _tipoNegocio = 'Comercio';
  final _nombreNegocio = TextEditingController();
  final _ingresos = TextEditingController();
  final _gastos = TextEditingController();
  final _patrimonio = TextEditingController();
  int _antiguedadAnios = 1;
  int _antiguedadMeses = 0;
  String _garantia = 'sin_garantia';
  bool _tieneRecibo = false;
  bool _tieneIgv = false;
  bool _tienePdt = false;
  double _monto = 5000;
  int _plazo = 12;
  final _firma = SignatureController();
  bool _veraz = false;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    if (a == null) return;
    _borradorId = a['borradorId'] as String?;
    if (a['paso'] is int) _paso = (a['paso'] as int).clamp(0, 3);
    if (a['monto'] is num) _monto = (a['monto'] as num).toDouble();
    if (a['plazo'] is num) _plazo = (a['plazo'] as num).toInt();
    final d = a['datos'] as Map<String, dynamic>?;
    if (d != null) {
      _doc.text = d['numero_documento']?.toString() ?? '';
      _nombres.text = d['nombres']?.toString() ?? '';
      _apellidos.text = d['apellidos']?.toString() ?? '';
      _telefono.text = d['telefono']?.toString() ?? '';
      final tn = (d['tipo_negocio']?.toString() ?? '').toLowerCase();
      _tipoNegocio = {'comercio': 'Comercio', 'servicios': 'Servicios', 'produccion': 'Produccion', 'agropecuario': 'Agropecuario'}[tn] ?? 'Comercio';
      _nombreNegocio.text = d['nombre_negocio']?.toString() ?? '';
      _ingresos.text = (d['ingresos_estimados'] ?? '').toString();
      if (d['monto_solicitado'] is num) _monto = (d['monto_solicitado'] as num).toDouble();
      if (d['plazo_meses'] is num) _plazo = (d['plazo_meses'] as num).toInt();
    }
  }

  bool get _requiereConyuge => _estadoCivil == 'Casado' || _estadoCivil == 'Conviviente';

  @override
  void dispose() {
    for (final c in [_doc, _nombres, _apellidos, _telefono, _ruc, _conyugeNombre, _conyugeDoc,
      _nombreNegocio, _ingresos, _gastos, _patrimonio]) {
      c.dispose();
    }
    _firma.dispose();
    super.dispose();
  }

  int get _antiguedadTotalMeses => _antiguedadAnios * 12 + _antiguedadMeses;

  Map<String, dynamic> _formData() => {
    'numero_documento': _doc.text.trim(),
    'nombres': _nombres.text.trim(),
    'apellidos': _apellidos.text.trim(),
    'telefono': _telefono.text.trim(),
    'ruc': _ruc.text.trim().isEmpty ? null : _ruc.text.trim(),
    'estado_civil': _estadoCivil,
    'grado_instruccion': _gradoInstruccion,
    'tiene_conyuge': _requiereConyuge,
    if (_requiereConyuge) 'conyuge_json': {
      'nombres': _conyugeNombre.text.trim(),
      'numero_documento': _conyugeDoc.text.trim(),
    },
    'tipo_negocio': _tipoNegocio,
    'nombre_negocio': _nombreNegocio.text.trim(),
    'ingresos_estimados': double.tryParse(_ingresos.text) ?? 0,
    'gastos_mensuales': double.tryParse(_gastos.text) ?? 0,
    'patrimonio_estimado': double.tryParse(_patrimonio.text),
    'antiguedad_negocio_meses': _antiguedadTotalMeses,
    'garantia': _garantia,
    'tiene_recibo_servicio': _tieneRecibo,
    'tiene_declaracion_igv': _tieneIgv,
    'tiene_pdt': _tienePdt,
    'monto_solicitado': _monto,
    'plazo_meses': _plazo,
  };

  bool get _tieneDatos => _doc.text.isNotEmpty || _nombres.text.isNotEmpty || _nombreNegocio.text.isNotEmpty;

  Future<void> _guardarBorrador() async {
    final asesor = ref.read(loginViewModelProvider).asesor;
    if (asesor == null) return;
    _borradorId ??= 'draft-${DateTime.now().millisecondsSinceEpoch}';
    final nombre = '${_nombres.text.trim()} ${_apellidos.text.trim()}'.trim();
    await ref.read(solicitudLocalProvider).guardarBorrador(
      id: _borradorId!, asesorId: asesor.id,
      clienteNombre: nombre.isEmpty ? 'Sin nombre' : nombre,
      pasoActual: _paso + 1, datos: _formData(), montoSolicitado: _monto,
    );
  }

  Future<void> _alSalir() async {
    if (!_tieneDatos) { if (mounted) Navigator.of(context).pop(); return; }
    final opcion = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Salir de la solicitud'),
        content: const Text('Tienes datos sin enviar. ¿Qué deseas hacer?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'cancelar'), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, 'descartar'), child: const Text('Descartar')),
          FilledButton(onPressed: () => Navigator.pop(context, 'guardar'), child: const Text('Guardar borrador')),
        ],
      ),
    );
    if (opcion == 'guardar') { await _guardarBorrador(); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Borrador guardado.'))); }
    if (opcion == 'guardar' || opcion == 'descartar') { if (mounted) Navigator.of(context).pop(); }
  }

  SimulacionCredito get _sim => Simulador.calcular(monto: _monto, plazoMeses: _plazo);

  bool _validarPaso(int paso) {
    switch (paso) {
      case 0: return _doc.text.trim().length == 8 && _nombres.text.trim().isNotEmpty && _apellidos.text.trim().isNotEmpty;
      case 1: return _nombreNegocio.text.trim().isNotEmpty && (double.tryParse(_ingresos.text) ?? 0) > 0;
      case 2: return true;
      case 3: return _firma.isNotEmpty && _veraz;
      default: return true;
    }
  }

  void _continuar() {
    if (!_validarPaso(_paso)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completa los campos obligatorios de este paso.')));
      return;
    }
    if (_paso < 3) { setState(() => _paso++); } else { _enviar(); }
  }

  void _enviar() {
    final datos = {
      ..._formData(),
      'moneda': 'PEN',
      'tipo_cuota': 'mensual',
      'destino_credito': 'Capital de trabajo',
      'cuota_estimada': _sim.cuotaMensual,
      'tea_referencial': _sim.teaReferencial,
      'firma_cliente_base64': base64Encode(utf8.encode('firma:${_doc.text.trim()}')),
    };
    context.push('/transmision', extra: datos);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(solicitudViewModelProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _alSalir(); },
      child: Scaffold(
        appBar: GradientAppBar(
          title: 'Solicitud de crédito',
          actions: [
            IconButton(icon: const Icon(Icons.folder_open), tooltip: 'Borradores',
                onPressed: () => context.push('/borradores')),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: StepperSolicitud(pasoActual: _paso + 1),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _contenidoPaso(),
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2))],
                ),
                child: Row(
                  children: [
                    if (_paso > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: state.enviando ? null : () => setState(() => _paso--),
                          child: const Text('Anterior'),
                        ),
                      ),
                    if (_paso > 0) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: state.enviando ? null : _continuar,
                        child: Text(_paso == 3 ? (state.enviando ? 'Enviando...' : 'Enviar') : 'Siguiente'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.background)),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(children: children)),
    );
  }

  Widget _contenidoPaso() {
    switch (_paso) {
      case 0:
        return Column(children: [
          _pasoHeader('Datos del cliente', Icons.person, 1),
          _card(children: [
            _campo(_doc, 'Documento (DNI)', numerico: true, max: 8),
            _campo(_nombres, 'Nombres'),
            _campo(_apellidos, 'Apellidos'),
            _campo(_telefono, 'Teléfono', numerico: true, max: 9),
            _campo(_ruc, 'RUC (opcional)', numerico: true, max: 11),
          ]),
          const SizedBox(height: 12),
          _pasoHeader('Información adicional', Icons.info_outline, null),
          _card(children: [
            DropdownButtonFormField<String>(
              value: _estadoCivil,
              decoration: const InputDecoration(labelText: 'Estado civil'),
              items: const ['Soltero', 'Casado', 'Conviviente', 'Divorciado', 'Viudo']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _estadoCivil = v ?? 'Soltero'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _gradoInstruccion,
              decoration: const InputDecoration(labelText: 'Grado de instrucción'),
              items: const ['Primaria', 'Secundaria', 'Técnico', 'Universitario']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _gradoInstruccion = v ?? 'Secundaria'),
            ),
            if (_requiereConyuge) ...[
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 4),
              const Text('Datos del cónyuge', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _campo(_conyugeNombre, 'Nombres del cónyuge'),
              _campo(_conyugeDoc, 'Documento del cónyuge', numerico: true, max: 8),
            ],
          ]),
        ]);
      case 1:
        return Column(children: [
          _pasoHeader('Datos del negocio', Icons.store, 2),
          _card(children: [
            DropdownButtonFormField<String>(
              value: _tipoNegocio,
              decoration: const InputDecoration(labelText: 'Tipo de negocio'),
              items: const ['Comercio', 'Servicios', 'Produccion', 'Agropecuario']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _tipoNegocio = v ?? 'Comercio'),
            ),
            const SizedBox(height: 10),
            _campo(_nombreNegocio, 'Nombre del negocio'),
            _campo(_ingresos, 'Ingresos mensuales (S/)', numerico: true),
            _campo(_gastos, 'Gastos mensuales (S/)', numerico: true),
            _campo(_patrimonio, 'Patrimonio estimado (S/, opcional)', numerico: true),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: DropdownButtonFormField<int>(
                value: _antiguedadAnios,
                decoration: const InputDecoration(labelText: 'Antigüedad (años)'),
                items: List.generate(31, (i) => i).map((a) => DropdownMenuItem(value: a, child: Text('$a'))).toList(),
                onChanged: (v) => setState(() => _antiguedadAnios = v ?? 0),
              )),
              const SizedBox(width: 12),
              Expanded(child: DropdownButtonFormField<int>(
                value: _antiguedadMeses,
                decoration: const InputDecoration(labelText: 'Meses'),
                items: List.generate(12, (i) => i).map((m) => DropdownMenuItem(value: m, child: Text('$m'))).toList(),
                onChanged: (v) => setState(() => _antiguedadMeses = v ?? 0),
              )),
            ]),
          ]),
          const SizedBox(height: 12),
          _pasoHeader('Garantía y formalidad', Icons.shield, null),
          _card(children: [
            DropdownButtonFormField<String>(
              value: _garantia,
              decoration: const InputDecoration(labelText: 'Garantía'),
              items: const [
                DropdownMenuItem(value: 'sin_garantia', child: Text('Sin garantía')),
                DropdownMenuItem(value: 'prenda', child: Text('Prenda')),
                DropdownMenuItem(value: 'hipotecaria', child: Text('Hipotecaria')),
                DropdownMenuItem(value: 'aval', child: Text('Aval')),
              ],
              onChanged: (v) => setState(() => _garantia = v ?? 'sin_garantia'),
            ),
            const SizedBox(height: 4),
            CheckboxListTile(value: _tieneRecibo, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Recibo de servicio (agua/luz)', style: TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _tieneRecibo = v ?? false)),
            CheckboxListTile(value: _tieneIgv, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Declaración IGV', style: TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _tieneIgv = v ?? false)),
            CheckboxListTile(value: _tienePdt, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('PDT (declaración anual)', style: TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _tienePdt = v ?? false)),
          ]),
        ]);
      case 2:
        return Column(children: [
          _pasoHeader('Condiciones del crédito', Icons.credit_card, 3),
          _card(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Monto:', style: TextStyle(fontWeight: FontWeight.w600)),
              Text(Formatters.soles(_monto), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18)),
            ]),
            Slider(value: _monto, min: 500, max: 150000, divisions: 299, activeColor: AppColors.primary,
              label: Formatters.soles(_monto), onChanged: (v) => setState(() => _monto = v)),
            const SizedBox(height: 4),
            DropdownButtonFormField<int>(
              value: _plazo,
              decoration: const InputDecoration(labelText: 'Plazo (meses)'),
              items: const [3, 6, 12, 18, 24, 36, 48, 60]
                  .map((m) => DropdownMenuItem(value: m, child: Text('$m meses'))).toList(),
              onChanged: (v) => setState(() => _plazo = v ?? 12),
            ),
          ]),
          const SizedBox(height: 12),
          _card(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Simulación', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                  const SizedBox(height: 8),
                  _resumenFila('Cuota mensual', Formatters.soles(_sim.cuotaMensual)),
                  _resumenFila('Total a pagar', Formatters.soles(_sim.totalPagar)),
                  _resumenFila('Costo financiero', Formatters.soles(_sim.costoFinanciero)),
                  _resumenFila('TEA referencial', '${_sim.teaReferencial}%'),
                ],
              ),
            ),
          ]),
        ]);
      default:
        return Column(children: [
          _pasoHeader('Resumen y firma', Icons.assignment_turned_in, 4),
          _card(children: [
            Row(children: [
              CircleAvatar(radius: 20, backgroundColor: AppColors.primary, child: const Icon(Icons.person, color: Colors.white, size: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text('${_nombres.text} ${_apellidos.text}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
            ]),
            const Divider(),
            _resumenFila('Documento', _doc.text),
            _resumenFila('Monto solicitado', Formatters.soles(_monto)),
            _resumenFila('Plazo', '$_plazo meses'),
            _resumenFila('Cuota estimada', Formatters.soles(_sim.cuotaMensual)),
            _resumenFila('Negocio', _nombreNegocio.text.isNotEmpty ? _nombreNegocio.text : '—'),
          ]),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.background)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Firma del cliente', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SignaturePad(controller: _firma),
                  const SizedBox(height: 4),
                  CheckboxListTile(
                    value: _veraz, activeColor: AppColors.primary, contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('El cliente declara que los datos son veraces.', style: TextStyle(fontSize: 13)),
                    onChanged: (v) => setState(() => _veraz = v ?? false)),
                ],
              ),
            ),
          ),
        ]);
    }
  }

  Widget _pasoHeader(String title, IconData icon, int? step) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (step != null)
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(child: Text('$step', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
            )
          else
            Icon(icon, size: 20, color: AppColors.textPrimary),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ],
      ),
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

  Widget _resumenFila(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(children: [
      Text('$k: ', style: const TextStyle(color: AppColors.textSecondary)),
      Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );
}
