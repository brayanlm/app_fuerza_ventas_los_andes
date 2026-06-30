import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/credito_model.dart';
import '../data/creditos_repository.dart';

enum CreditoStatus { idle, loading, ready, error, saving }

class CreditoState {
  final CreditoStatus status;
  final List<CreditoItem> items;
  final String? error;
  final PreEvaluacionResult? preEval;

  const CreditoState({
    this.status = CreditoStatus.idle, this.items = const [],
    this.error, this.preEval,
  });

  CreditoState copyWith({
    CreditoStatus? status, List<CreditoItem>? items,
    String? error, PreEvaluacionResult? preEval,
    bool limpiarError = false,
  }) => CreditoState(
    status: status ?? this.status, items: items ?? this.items,
    error: limpiarError ? null : (error ?? this.error),
    preEval: preEval ?? this.preEval,
  );
}

class CreditoViewModel extends StateNotifier<CreditoState> {
  final CreditosLocalRepository _repo;
  String? _asesorId;

  CreditoViewModel(this._repo) : super(const CreditoState());

  Future<void> cargar(String asesorId) async {
    _asesorId = asesorId;
    state = state.copyWith(status: CreditoStatus.loading, limpiarError: true);
    try {
      final items = await _repo.listar(asesorId);
      state = state.copyWith(status: CreditoStatus.ready, items: items);
    } catch (e) {
      state = state.copyWith(status: CreditoStatus.error, error: 'Error al cargar creditos.');
    }
  }

  void preEvaluar(double monto, int plazoMeses, double ingreso) {
    state = state.copyWith(preEval: PreEvaluacionResult.calcular(monto, plazoMeses, ingreso));
  }

  void limpiarPreEval() => state = state.copyWith(preEval: null);

  Future<bool> solicitar(Map<String, dynamic> body) async {
    state = state.copyWith(status: CreditoStatus.saving, limpiarError: true);
    try {
      final credito = CreditoItem(
        id: const Uuid().v4(),
        clienteId: body['cliente_id'] as String?,
        monto: (body['monto'] as num?)?.toDouble() ?? 0,
        plazoMeses: (body['plazo_meses'] as num?)?.toInt() ?? 0,
        destino: body['destino'] as String?,
        ingresoCliente: (body['ingreso_cliente'] as num?)?.toDouble(),
        asesorId: _asesorId,
        estado: 'PENDIENTE',
        pendienteSync: true,
        createdAt: DateTime.now().toIso8601String(),
      );
      await _repo.crearLocal(credito);
      await _repo.sincronizarCreacion(credito);
      if (_asesorId != null) await cargar(_asesorId!);
      return true;
    } catch (e) {
      state = state.copyWith(status: CreditoStatus.ready, error: e.toString());
      return false;
    }
  }
}

final creditoViewModelProvider = StateNotifierProvider<CreditoViewModel, CreditoState>((ref) {
  return CreditoViewModel(ref.watch(creditosLocalRepositoryProvider));
});
