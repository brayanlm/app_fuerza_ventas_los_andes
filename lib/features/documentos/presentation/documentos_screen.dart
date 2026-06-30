import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/section_header.dart';

const double _umbralNitidez = 80;

Future<double> _varianzaLaplaciano(String path) async {
  final decoded = img.decodeImage(await File(path).readAsBytes());
  if (decoded == null) return 0;
  final gray = img.grayscale(img.copyResize(decoded, width: 400));
  final lap = img.convolution(gray, filter: const [0, 1, 0, 1, -4, 1, 0, 1, 0]);
  double sum = 0, sumSq = 0;
  final n = lap.width * lap.height;
  for (var y = 0; y < lap.height; y++) {
    for (var x = 0; x < lap.width; x++) {
      final l = img.getLuminance(lap.getPixel(x, y)).toDouble();
      sum += l;
      sumSq += l * l;
    }
  }
  if (n == 0) return 0;
  final mean = sum / n;
  return (sumSq / n) - mean * mean;
}

class DocumentosScreen extends StatefulWidget {
  const DocumentosScreen({super.key});
  @override
  State<DocumentosScreen> createState() => _DocumentosScreenState();
}

class _DocumentosScreenState extends State<DocumentosScreen> {
  final _picker = ImagePicker();

  static const _docs = <String, (String, bool)>{
    'dni_anverso': ('DNI (anverso)', true),
    'dni_reverso': ('DNI (reverso)', true),
    'foto_negocio': ('Foto del negocio', true),
    'foto_visita': ('Foto asesor con cliente', true),
    'ruc': ('RUC', false),
    'recibo_servicios': ('Recibo de servicios', false),
  };

  final Map<String, String> _capturas = {};
  final Map<String, double> _nitidez = {};
  final Map<String, int> _tamanios = {};

  Future<void> _capturar(String tipo) async {
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        maxWidth: 1600,
      );
      if (foto == null) return;
      final v = await _varianzaLaplaciano(foto.path);
      if (v < _umbralNitidez) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Foto borrosa'),
              content: Text('La imagen no es lo bastante nítida (puntaje ${v.toStringAsFixed(0)}). Por favor, retómala con mejor enfoque.'),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
            ),
          );
        }
        return;
      }
      final (path, kb) = await _comprimirAUmbral(foto.path);
      setState(() { _capturas[tipo] = path; _nitidez[tipo] = v; _tamanios[tipo] = kb; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir la cámara.')));
    }
  }

  Future<(String, int)> _comprimirAUmbral(String path) async {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return (path, (bytes.length / 1024).round());
    var q = 90;
    var out = img.encodeJpg(decoded, quality: q);
    while (out.length > 800 * 1024 && q > 30) { q -= 10; out = img.encodeJpg(decoded, quality: q); }
    final nuevoPath = '$path.c.jpg';
    await File(nuevoPath).writeAsBytes(out);
    return (nuevoPath, (out.length / 1024).round());
  }

  void _verImagen(String tipo) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(minScale: 0.5, maxScale: 4,
                child: Center(child: Image.file(File(_capturas[tipo]!)))),
            ),
            Positioned(top: 8, right: 8,
              child: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context))),
            Positioned(left: 0, right: 0, bottom: 20,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                  icon: const Icon(Icons.refresh), label: const Text('Retomar'),
                  onPressed: () { Navigator.pop(context); _capturar(tipo); },
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                  icon: const Icon(Icons.delete_outline), label: const Text('Eliminar'),
                  onPressed: () => _eliminar(tipo),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eliminar(String tipo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar documento'),
        content: const Text('¿Seguro que deseas eliminar esta foto?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() { _capturas.remove(tipo); _nitidez.remove(tipo); _tamanios.remove(tipo); });
    if (mounted) Navigator.of(context).pop();
  }

  bool get _obligatoriosListos => _docs.entries.where((e) => e.value.$2).every((e) => _capturas.containsKey(e.key));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GradientAppBar(title: 'Documentos'),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const SectionHeader(icon: Icons.camera_alt, title: 'Documentos requeridos'),
          const SizedBox(height: 4),
          ..._docs.entries.map((e) {
            final tipo = e.key;
            final (label, obligatorio) = e.value;
            final listo = _capturas.containsKey(tipo);
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: listo ? AppColors.success.withValues(alpha: 0.3) : AppColors.background),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => listo ? _verImagen(tipo) : _capturar(tipo),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      listo
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(_capturas[tipo]!), width: 48, height: 48, fit: BoxFit.cover),
                            )
                          : Container(
                              width: 48, height: 48,
                              decoration: BoxDecoration(
                                color: obligatorio ? AppColors.danger.withValues(alpha: 0.08) : AppColors.warning.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(obligatorio ? Icons.error_outline : Icons.schedule, color: obligatorio ? AppColors.danger : AppColors.warning, size: 22),
                            ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            const SizedBox(height: 2),
                            Text(
                              listo ? 'LISTO · ${_tamanios[tipo] ?? '-'} KB' : (obligatorio ? 'Obligatorio' : 'Opcional'),
                              style: TextStyle(color: listo ? AppColors.success : AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(listo ? Icons.zoom_in : Icons.camera_alt, size: 20),
                        color: listo ? AppColors.primary : AppColors.textSecondary,
                        tooltip: listo ? 'Ver / gestionar' : 'Capturar',
                        onPressed: () => listo ? _verImagen(tipo) : _capturar(tipo),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _obligatoriosListos
                  ? () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Documentos listos. Continúa con el envío.')))
                  : null,
              icon: const Icon(Icons.check_circle),
              label: const Text('Documentos completos'),
            ),
          ),
          if (!_obligatoriosListos)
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
                    Icon(Icons.info_outline, size: 16, color: AppColors.warning),
                    SizedBox(width: 8),
                    Expanded(child: Text('Captura todos los documentos obligatorios para continuar.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
