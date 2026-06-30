import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../domain/cliente_model.dart';
import 'clientes_viewmodel.dart';

class NuevoClienteScreen extends ConsumerStatefulWidget {
  const NuevoClienteScreen({super.key});

  @override
  ConsumerState<NuevoClienteScreen> createState() => _NuevoClienteScreenState();
}

class _NuevoClienteScreenState extends ConsumerState<NuevoClienteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _dniCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _ingresoCtrl = TextEditingController();

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _dniCtrl.dispose();
    _direccionCtrl.dispose();
    _telefonoCtrl.dispose();
    _ingresoCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    final asesor = ref.read(loginViewModelProvider).asesor;
    if (asesor == null) return;

    final cliente = Cliente(
      id: const Uuid().v4(),
      nombre: _nombreCtrl.text.trim(),
      dni: _dniCtrl.text.trim(),
      direccion: _direccionCtrl.text.trim(),
      telefono: _telefonoCtrl.text.trim(),
      ingresoMensual: double.tryParse(_ingresoCtrl.text.trim()) ?? 0,
      asesorId: asesor.id,
      createdAt: DateTime.now().toIso8601String(),
    );

    final ok = await ref.read(clientesViewModelProvider.notifier).crear(cliente);
    if (!context.mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cliente registrado correctamente.'), backgroundColor: AppColors.success));
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(clientesViewModelProvider).error ?? 'Error al guardar.'),
            backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(clientesViewModelProvider).status == ClientesStatus.saving;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GradientAppBar(title: 'Nuevo cliente'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field('Nombre completo', _nombreCtrl, hint: 'Nombres y apellidos'),
              _field('DNI', _dniCtrl, hint: '8 digitos', keyboardType: TextInputType.number, maxLength: 8),
              _field('Direccion', _direccionCtrl, hint: 'Domicilio'),
              _field('Telefono', _telefonoCtrl, hint: 'Celular', keyboardType: TextInputType.phone),
              _field('Ingreso mensual (S/)', _ingresoCtrl, hint: '0.00', keyboardType: TextInputType.number),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving ? null : _guardar,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                child: saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Guardar cliente', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {String? hint, TextInputType? keyboardType, int? maxLength}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl, decoration: InputDecoration(labelText: label, hintText: hint),
        keyboardType: keyboardType, maxLength: maxLength,
        validator: (v) => (v == null || v.trim().isEmpty) ? '$label es requerido' : null,
      ),
    );
  }
}
