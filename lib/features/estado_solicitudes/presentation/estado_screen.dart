import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../solicitud/data/solicitud_repository.dart';
import '../../solicitud/domain/solicitud_model.dart';
import '../../solicitud/presentation/solicitud_viewmodel.dart';

class EstadoScreen extends ConsumerStatefulWidget {
  const EstadoScreen({super.key});

  @override
  ConsumerState<EstadoScreen> createState() => _EstadoScreenState();
}

class _EstadoScreenState extends ConsumerState<EstadoScreen> {
  Timer? _timer;

  static const _tabs = <String, List<String>>{
    'Enviadas': ['enviado', 'pendiente'],
    'En comite': ['recibido_comite', 'en_evaluacion'],
    'Aprobadas': ['aprobado', 'condicionado'],
    'Desembolsadas': ['desembolsado'],
    'Rechazadas': ['rechazado'],
  };

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) ref.invalidate(solicitudesHistorialProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(solicitudesHistorialProvider);

    return async.when(
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (_, __) => const Scaffold(
          body: Center(child: Text('No se pudo cargar el tablero.'))),
      data: (lista) => DefaultTabController(
        length: _tabs.length,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.onPrimary,
            iconTheme: const IconThemeData(color: AppColors.onPrimary),
            title: const Text('Estado de solicitudes',
                style: TextStyle(color: AppColors.onPrimary)),
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppColors.brandGradient,
                ),
              ),
            ),
            bottom: TabBar(
              isScrollable: true,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: _tabs.entries.map((e) {
                final n =
                    lista.where((s) => e.value.contains(s.estado)).length;
                return Tab(text: '${e.key} ($n)');
              }).toList(),
            ),
          ),
          body: TabBarView(
            children: _tabs.values.map((estados) {
              final items =
                  lista.where((s) => estados.contains(s.estado)).toList();
              if (items.isEmpty) {
                return const Center(child: Text('Sin solicitudes.'));
              }
              return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(solicitudesHistorialProvider),
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) => _SolicitudCard(s: items[i]),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

Color _colorEstado(String estado) {
  switch (estado) {
    case 'aprobado':
    case 'desembolsado':
      return AppColors.success;
    case 'rechazado':
      return AppColors.danger;
    case 'condicionado':
      return AppColors.warning;
    default:
      return AppColors.info;
  }
}

class _SolicitudCard extends StatelessWidget {
  final SolicitudResumen s;
  const _SolicitudCard({required this.s});

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(s.estado);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        title: Text(s.clienteNombre,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${s.numeroExpediente} · ${Formatters.soles(s.montoSolicitado)}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(s.estado.toUpperCase(),
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        ),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _DetalleSheet(s: s),
        ),
      ),
    );
  }
}

class _DetalleSheet extends ConsumerStatefulWidget {
  final SolicitudResumen s;
  const _DetalleSheet({required this.s});
  @override
  ConsumerState<_DetalleSheet> createState() => _DetalleSheetState();
}

class _DetalleSheetState extends ConsumerState<_DetalleSheet> {
  final _nota = TextEditingController();
  bool _guardando = false;
  Map<String, dynamic>? _estadoFlujo;
  Map<String, dynamic>? _evaluacion;
  Map<String, dynamic>? _buro;
  bool _cargandoFlujo = true;

  @override
  void initState() {
    super.initState();
    _cargarFlujo();
  }

  Future<void> _cargarFlujo() async {
    final repo = ref.read(solicitudRepositoryProvider);
    final flujo = await repo.obtenerEstadoFlujo(widget.s.id);
    final eval = await repo.obtenerEvaluacion(widget.s.id);
    final buro = await repo.obtenerBuro(widget.s.id);
    if (mounted) {
      setState(() {
        _estadoFlujo = flujo;
        _evaluacion = eval;
        _buro = buro;
        _cargandoFlujo = false;
      });
    }
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _agregarNota() async {
    if (_nota.text.trim().isEmpty) return;
    setState(() => _guardando = true);
    await ref
        .read(solicitudRepositoryProvider)
        .agregarNota(widget.s.id, _nota.text.trim());
    _nota.clear();
    ref.invalidate(notasProvider(widget.s.id));
    if (mounted) setState(() => _guardando = false);
  }

  Future<void> _compartirPdf() async {
    final s = widget.s;
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Banco de los Andes — Estado de solicitud',
                style: pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Text('Cliente: ${s.clienteNombre}'),
            pw.Text('Expediente: ${s.numeroExpediente}'),
            pw.Text('Monto solicitado: ${Formatters.soles(s.montoSolicitado)}'),
            pw.Text('Estado actual: ${s.estado.toUpperCase()}'),
            if (s.createdAt != null) pw.Text('Fecha: ${s.createdAt}'),
            pw.SizedBox(height: 20),
            pw.Text('Documento generado desde la App Fuerza de Ventas.',
                style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
    await Printing.sharePdf(
        bytes: await doc.save(), filename: 'estado_${s.numeroExpediente}.pdf');
  }

  Widget _buildCheckItem(String label, bool? ok) {
    final hecho = ok ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            hecho ? Icons.check_circle : Icons.radio_button_unchecked,
            color: hecho ? AppColors.success : AppColors.neutral,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13,
                    color: hecho
                        ? AppColors.textPrimary
                        : AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    const etapas = [
      'enviado',
      'pendiente',
      'en_evaluacion',
      'aprobado',
      'desembolsado'
    ];
    final idxActual = etapas.indexOf(s.estado);
    final notas = ref.watch(notasProvider(s.id));

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(s.clienteNombre,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.share, color: AppColors.primary),
                  tooltip: 'Compartir PDF',
                  onPressed: _compartirPdf,
                ),
              ],
            ),
            Text('${s.numeroExpediente} · ${Formatters.soles(s.montoSolicitado)}',
                style: const TextStyle(color: AppColors.textSecondary)),
            const Divider(height: 20),

            // ── Línea de tiempo de estados ──
            ...List.generate(etapas.length, (i) {
              final hecho = idxActual >= 0 && i <= idxActual;
              return Row(
                children: [
                  Icon(
                    hecho ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: hecho ? AppColors.success : AppColors.neutral,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(etapas[i].replaceAll('_', ' '),
                      style: TextStyle(
                          color: hecho
                              ? AppColors.textPrimary
                              : AppColors.textSecondary)),
                ],
              );
            }),
            const Divider(height: 20),

            // ── Checklist de gates del flujo ──
            if (_cargandoFlujo)
              const LinearProgressIndicator()
            else ...[
              const Text('Requisitos para comité',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              _buildCheckItem('Visita registrada',
                  _estadoFlujo?['visita_registrada'] as bool?),
              _buildCheckItem('Pre-evaluación realizada',
                  _estadoFlujo?['preevaluacion_realizada'] as bool?),
              _buildCheckItem('Buró consultado',
                  _estadoFlujo?['buro_consultado'] as bool?),
              _buildCheckItem('Documentos completos',
                  _estadoFlujo?['documentos_completos'] as bool?),
              _buildCheckItem('Firma capturada',
                  _estadoFlujo?['firma_capturada'] as bool?),
              const SizedBox(height: 8),

              // ── Botones para ver resultados ──
              if (_evaluacion != null)
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.assessment, color: AppColors.primary),
                    title: const Text('Pre-evaluación', style: TextStyle(fontSize: 13)),
                    subtitle: Text(
                      '${_evaluacion!['resultado']} · Puntaje: ${_evaluacion!['puntaje']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () => _mostrarEvaluacion(),
                  ),
                ),
              if (_buro != null)
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.business, color: AppColors.warning),
                    title: const Text('Buró de crédito', style: TextStyle(fontSize: 13)),
                    subtitle: Text(
                      '${_buro!['calificacion']} · Deuda: ${Formatters.soles((_buro!['deuda_total'] as num).toDouble())}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () => _mostrarBuro(),
                  ),
                ),
              if (_buro != null || _evaluacion != null)
                const Divider(height: 20),
            ],

            // ── Notas internas ──
            const Text('Notas internas (privadas)',
                style: TextStyle(fontWeight: FontWeight.w700)),
            notas.when(
              loading: () => const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator()),
              error: (_, __) => const Text('No se pudieron cargar las notas.'),
              data: (lista) => lista.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('Sin notas.',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : Column(
                      children: lista
                          .map((n) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.sticky_note_2,
                                    size: 18),
                                title: Text(n),
                              ))
                          .toList(),
                    ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nota,
                    maxLength: 500,
                    decoration: const InputDecoration(
                        hintText: 'Agregar nota interna...',
                        counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send, color: AppColors.primary),
                  onPressed: _guardando ? null : _agregarNota,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _mostrarEvaluacion() {
    final e = _evaluacion!;
    final color = switch (e['resultado'] as String?) {
      'APTO' => AppColors.success,
      'NO_PROCEDE' => AppColors.danger,
      _ => AppColors.warning,
    };
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.assessment, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Pre-evaluación'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detalleFila('Resultado', e['resultado'] as String? ?? ''),
            _detalleFila('Puntaje', '${e['puntaje']}/100'),
            _detalleFila('Ingreso mensual',
                Formatters.soles((e['ingreso_mensual'] as num).toDouble())),
            _detalleFila('Monto solicitado',
                Formatters.soles((e['monto_solicitado'] as num).toDouble())),
            _detalleFila('Plazo', '${e['plazo']} meses'),
            _detalleFila('Cuota estimada',
                Formatters.soles((e['cuota_estimada'] as num?)?.toDouble() ?? 0)),
            _detalleFila('Ratio cuota/ingreso',
                '${((e['ratio_cuota_ingreso'] as num?)?.toDouble() ?? 0) * 100}%'),
            _detalleFila('Observaciones',
                e['observaciones'] as String? ?? ''),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _mostrarBuro() {
    final b = _buro!;
    final enLista = b['en_lista_negra'] as bool? ?? false;
    final color = enLista
        ? AppColors.danger
        : switch (b['calificacion'] as String?) {
            'NORMAL' => AppColors.success,
            'CPP' => AppColors.warning,
            _ => AppColors.danger,
          };
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.business, color: AppColors.warning),
            const SizedBox(width: 8),
            const Text('Buró de crédito'),
            if (enLista)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('BLOQUEADO',
                    style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detalleFila('Calificación SBS', b['calificacion'] as String? ?? ''),
            _detalleFila('Entidades con deuda',
                '${b['entidades_con_deuda'] ?? 0}'),
            _detalleFila('Deuda total',
                Formatters.soles((b['deuda_total'] as num).toDouble())),
            _detalleFila('Mayor deuda',
                Formatters.soles((b['mayor_deuda'] as num).toDouble())),
            _detalleFila('Días mayor mora', '${b['dias_mayor_mora'] ?? 0}'),
            if (b['recomendacion'] != null)
              _detalleFila('Recomendación', b['recomendacion'] as String),
            if (b['motivo_bloqueo'] != null)
              _detalleFila('Motivo bloqueo', b['motivo_bloqueo'] as String),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _detalleFila(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
