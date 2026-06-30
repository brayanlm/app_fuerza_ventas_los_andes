import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/semaforo_riesgo.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../cartera/presentation/cartera_viewmodel.dart';
import '../data/ficha_repository.dart';
import '../domain/ficha_model.dart';
import 'ficha_viewmodel.dart';

class FichaScreen extends ConsumerWidget {
  final String clienteId;
  final String? carteraId;
  const FichaScreen({super.key, required this.clienteId, this.carteraId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fichaViewModelProvider(clienteId));

    return Scaffold(
      appBar: const GradientAppBar(title: 'Ficha del cliente'),
      bottomNavigationBar: carteraId == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  icon: const Icon(Icons.assignment_turned_in),
                  label: const Text('Registrar resultado de visita'),
                  onPressed: () => _registrarVisita(context, ref),
                ),
              ),
            ),
      body: switch (state.status) {
        FichaStatus.loading => const Center(child: CircularProgressIndicator()),
        FichaStatus.error => Center(child: Text(state.error ?? 'Error al cargar')),
        FichaStatus.ready => _Contenido(ficha: state.ficha!),
      },
    );
  }

  void _registrarVisita(BuildContext context, WidgetRef ref) {
    const opciones = {
      'visitado': 'Visitado',
      'no_encontrado': 'No encontrado',
      'reagendado': 'Reagendar',
      'negocio_cerrado': 'Negocio cerrado',
    };
    final obsCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.assignment_turned_in, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                const Text('Resultado de la visita',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: obsCtrl,
              maxLength: 200,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Observación (opcional)'),
            ),
            const SizedBox(height: 4),
            ...opciones.entries.map((e) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_circle_outline, color: AppColors.primary, size: 22),
              title: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w500)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
              onTap: () async {
                final (lat, lng) = await ubicacionVisita(context);
                await ref.read(carteraViewModelProvider.notifier).marcarVisita(
                  carteraId!, resultado: e.key, observacion: obsCtrl.text.trim(), lat: lat, lng: lng);
                if (context.mounted) Navigator.pop(context);
                if (context.mounted) context.pop();
              },
            )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

Future<(double?, double?)> ubicacionVisita(BuildContext context) async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return _pedirCoordenadasManual(context);
    }
    final p = await Geolocator.getCurrentPosition().timeout(const Duration(seconds: 5));
    return (p.latitude, p.longitude);
  } catch (_) {
    return _pedirCoordenadasManual(context);
  }
}

Future<(double?, double?)> _pedirCoordenadasManual(BuildContext context) async {
  final latCtrl = TextEditingController();
  final lngCtrl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Coordenadas de la visita'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: latCtrl, keyboardType: TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Latitud')),
          TextField(controller: lngCtrl, keyboardType: TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Longitud')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Sin coordenadas')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Usar')),
      ],
    ),
  );
  if (ok != true) return (null, null);
  return (double.tryParse(latCtrl.text.replaceAll(',', '.')), double.tryParse(lngCtrl.text.replaceAll(',', '.')));
}

class _Contenido extends StatelessWidget {
  final FichaCliente ficha;
  const _Contenido({required this.ficha});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _Encabezado(ficha: ficha),
        const SizedBox(height: 12),
        _SeccionContacto(ficha: ficha),
        const SizedBox(height: 8),
        _BotonUbicacionNegocio(clienteId: ficha.id),
        const SizedBox(height: 12),
        _SeccionPosicion(pos: ficha.posicion),
        const SizedBox(height: 12),
        if (ficha.comportamiento.isNotEmpty) ...[
          _SeccionComportamiento(datos: ficha.comportamiento, ind: ficha.indicadores),
          const SizedBox(height: 12),
        ],
        _SeccionHistorial(historial: ficha.historial),
        const SizedBox(height: 12),
        _SeccionOferta(ficha: ficha),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Nueva Solicitud de Crédito'),
            onPressed: () => context.push('/solicitud', extra: {
              'datos': {
                'numero_documento': ficha.numeroDocumento,
                'nombres': ficha.nombres,
                'apellidos': ficha.apellidos,
                'telefono': ficha.telefono,
                'tipo_negocio': ficha.tipoNegocio,
                'nombre_negocio': ficha.nombreNegocio,
              },
            }),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final String titulo;
  final Widget child;
  const _Tarjeta({required this.titulo, required this.child});
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.background)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const Divider(height: 16),
          child,
        ]),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final FichaCliente ficha;
  const _Encabezado({required this.ficha});

  String get _iniciales {
    final n = ficha.nombres.isNotEmpty ? ficha.nombres[0] : '';
    final a = ficha.apellidos.isNotEmpty ? ficha.apellidos[0] : '';
    return '$n$a'.toUpperCase();
  }

  Future<void> _llamar() async {
    final tel = ficha.telefono;
    if (tel == null || tel.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: tel);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.background)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary,
                  child: Text(_iniciales, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ficha.nombreCompleto, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.badge, size: 14, color: AppColors.textSecondary.withValues(alpha: 0.6)),
                          const SizedBox(width: 4),
                          Text('Doc. ${ficha.numeroDocumento}', style: const TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SemaforoRiesgo(calificacionSbs: ficha.calificacionSbs),
                const Spacer(),
                if ((ficha.telefono ?? '').isNotEmpty)
                  FilledButton.tonalIcon(
                    onPressed: _llamar,
                    icon: const Icon(Icons.call, size: 16),
                    label: const Text('Llamar'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonUbicacionNegocio extends ConsumerStatefulWidget {
  final String clienteId;
  const _BotonUbicacionNegocio({required this.clienteId});
  @override
  ConsumerState<_BotonUbicacionNegocio> createState() => _BotonUbicacionNegocioState();
}

class _BotonUbicacionNegocioState extends ConsumerState<_BotonUbicacionNegocio> {
  bool _cargando = false;

  Future<void> _actualizar() async {
    setState(() => _cargando = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _msg('Permiso de ubicación denegado.'); return;
      }
      final pos = await Geolocator.getCurrentPosition();
      String dir = '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) {
          final m = marks.first;
          dir = [m.thoroughfare, m.subLocality, m.locality, m.administrativeArea]
              .where((e) => e != null && e.isNotEmpty).join(', ');
        }
      } catch (_) {}

      if (!mounted) return;
      final ctrl = TextEditingController(text: dir);
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Ubicación del negocio'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Lat ${pos.latitude.toStringAsFixed(5)}, Lng ${pos.longitude.toStringAsFixed(5)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            TextField(controller: ctrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Dirección aproximada')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Descartar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmar')),
          ],
        ),
      );
      if (confirmar != true) return;
      final ok = await ref.read(fichaRepositoryProvider).actualizarUbicacion(
        clienteId: widget.clienteId, lat: pos.latitude, lng: pos.longitude, direccion: ctrl.text.trim());
      _msg(ok ? 'Ubicación del negocio actualizada.' : 'Ubicación capturada (se sincronizará luego).');
    } catch (_) { _msg('No se pudo obtener la ubicación.'); }
    finally { if (mounted) setState(() => _cargando = false); }
  }

  void _msg(String m) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m))); }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: _cargando
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.my_location, size: 18),
        label: const Text('Actualizar ubicación del negocio'),
        onPressed: _cargando ? null : _actualizar,
      ),
    );
  }
}

class _SeccionContacto extends StatelessWidget {
  final FichaCliente ficha;
  const _SeccionContacto({required this.ficha});
  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Contacto y Negocio',
      child: Column(
        children: [
          _fila(Icons.phone, 'Teléfono', ficha.telefono ?? '—'),
          _fila(Icons.location_on, 'Dirección', ficha.direccion ?? '—'),
          _fila(Icons.store, 'Negocio', '${ficha.nombreNegocio ?? '—'} (${ficha.tipoNegocio ?? '—'})'),
          _fila(Icons.schedule, 'Antigüedad', '${ficha.antiguedadNegocioMeses ?? 0} meses'),
        ],
      ),
    );
  }

  Widget _fila(IconData icon, String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(icon, size: 18, color: AppColors.textSecondary.withValues(alpha: 0.6)),
      const SizedBox(width: 10),
      Text('$label: ', style: const TextStyle(color: AppColors.textSecondary)),
      Expanded(child: Text(valor, style: const TextStyle(fontWeight: FontWeight.w500))),
    ]),
  );
}

class _SeccionPosicion extends StatelessWidget {
  final PosicionCliente pos;
  const _SeccionPosicion({required this.pos});
  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Posición en el Sistema',
      child: Column(children: [
        Row(children: [
          _kpi('Deuda total', Formatters.soles(pos.deudaTotal), AppColors.primary),
          _kpi('Cuentas vigentes', '${pos.cuentasVigentes}', AppColors.success),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _kpi('Cuentas en mora', '${pos.cuentasMora}', pos.cuentasMora > 0 ? AppColors.danger : AppColors.success),
          _kpi('Mayor mora', '${pos.diasMayorMora} d', pos.diasMayorMora > 0 ? AppColors.danger : AppColors.success),
        ]),
      ]),
    );
  }

  Widget _kpi(String label, String valor, Color color) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      Text(valor, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
    ]),
  );
}

class _SeccionComportamiento extends StatelessWidget {
  final List<int> datos;
  final IndicadoresComportamiento? ind;
  const _SeccionComportamiento({required this.datos, this.ind});

  static const _meses = ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  Color _color(int v) => switch (v) { 1 => AppColors.success, 2 => AppColors.danger, _ => AppColors.neutral };

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Comportamiento de Pagos (12 meses)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 140,
          child: BarChart(BarChartData(
            maxY: 2, alignment: BarChartAlignment.spaceAround,
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
                getTitlesWidget: (v, _) { final i = v.toInt(); return i < 0 || i >= _meses.length ? const SizedBox() : Text(_meses[i], style: const TextStyle(fontSize: 9)); },
              )),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(datos.length, (i) {
              final v = datos[i];
              return BarChartGroupData(x: i, barRods: [BarChartRodData(toY: v == 0 ? 0.4 : v.toDouble(), color: _color(v), width: 9, borderRadius: BorderRadius.circular(2))]);
            }),
          )),
        ),
        const SizedBox(height: 8),
        const Wrap(spacing: 12, children: [
          _Leyenda(color: AppColors.success, texto: 'Puntual'),
          _Leyenda(color: AppColors.danger, texto: 'Con mora'),
          _Leyenda(color: AppColors.neutral, texto: 'Sin cuota'),
        ]),
        if (ind != null) ...[
          const Divider(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _ind('% puntual', '${ind!.pctPuntual}%'),
            _ind('Mora prom.', '${ind!.diasPromMora} d'),
            _ind('Pagado', Formatters.soles(ind!.montoPagado)),
          ]),
        ],
      ]),
    );
  }

  Widget _ind(String label, String valor) => Column(children: [
    Text(valor, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
    Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
  ]);
}

class _Leyenda extends StatelessWidget {
  final Color color;
  final String texto;
  const _Leyenda({required this.color, required this.texto});
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 11, height: 11, color: color),
    const SizedBox(width: 4),
    Text(texto, style: const TextStyle(fontSize: 11)),
  ]);
}

class _SeccionHistorial extends StatelessWidget {
  final List<CreditoHistorial> historial;
  const _SeccionHistorial({required this.historial});
  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Historial Crediticio (${historial.length})',
      child: historial.isEmpty
          ? const Text('Sin créditos registrados.', style: TextStyle(color: AppColors.textSecondary))
          : Column(children: historial.map((c) {
              final pct = c.cuotasTotal == 0 ? 0 : ((c.cuotasPagadas / c.cuotasTotal) * 100).round();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: _estadoColor(c.estado).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(_estadoIcon(c.estado), color: _estadoColor(c.estado), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${c.producto} · ${Formatters.soles(c.montoDesembolsado)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${c.plazoMeses} cuotas · TEA ${c.tea}% · $pct% pagado', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ])),
                  StatusBadge(label: c.estado.toUpperCase(), color: _estadoColor(c.estado)),
                ]),
              );
            }).toList()),
    );
  }

  Color _estadoColor(String e) => e == 'vencido' ? AppColors.danger : AppColors.success;
  IconData _estadoIcon(String e) => e == 'vencido' ? Icons.warning : Icons.check_circle;
}

class _SeccionOferta extends StatelessWidget {
  final FichaCliente ficha;
  const _SeccionOferta({required this.ficha});

  @override
  Widget build(BuildContext context) {
    final oferta = ficha.oferta;
    if (oferta == null) {
      return _Tarjeta(
        titulo: 'Oferta Vigente',
        child: const Text('Sin oferta vigente. Puede iniciar solicitud nueva.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    final o = oferta;
    return Card(
      color: const Color(0xFFE8F5E9),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.success)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.verified, color: AppColors.success, size: 18),
            ),
            const SizedBox(width: 8),
            const Text('Oferta Preaprobada', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.success)),
          ]),
          const SizedBox(height: 10),
          Text('Hasta', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(Formatters.soles(o.montoMaximo), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Plazo ${o.plazoSugeridoMeses} meses · TEA ${o.teaReferencial}% · Confianza ${o.scoreConfianza}%',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          if (o.fechaVencimiento != null)
            Text('Vigente hasta ${o.fechaVencimiento}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
              icon: const Icon(Icons.assignment_turned_in),
              label: const Text('Usar esta oferta'),
              onPressed: () => context.push('/solicitud', extra: {
                'monto': o.montoMaximo, 'plazo': o.plazoSugeridoMeses,
                'datos': {
                  'numero_documento': ficha.numeroDocumento, 'nombres': ficha.nombres,
                  'apellidos': ficha.apellidos, 'telefono': ficha.telefono,
                  'tipo_negocio': ficha.tipoNegocio, 'nombre_negocio': ficha.nombreNegocio,
                  'monto_solicitado': o.montoMaximo, 'plazo_meses': o.plazoSugeridoMeses,
                },
              }),
            ),
          ),
        ]),
      ),
    );
  }
}
