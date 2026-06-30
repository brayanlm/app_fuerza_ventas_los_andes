import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/clientes_repository.dart';
import '../domain/cliente_model.dart';

enum ClientesStatus { idle, loading, ready, error, saving }

class ClientesState {
  final ClientesStatus status;
  final List<Cliente> items;
  final List<Cliente> filtered;
  final String query;
  final String? error;

  const ClientesState({
    this.status = ClientesStatus.idle, this.items = const [],
    this.filtered = const [], this.query = '', this.error,
  });

  ClientesState copyWith({
    ClientesStatus? status, List<Cliente>? items,
    List<Cliente>? filtered, String? query, String? error,
    bool limpiarError = false,
  }) => ClientesState(
    status: status ?? this.status, items: items ?? this.items,
    filtered: filtered ?? this.filtered, query: query ?? this.query,
    error: limpiarError ? null : (error ?? this.error),
  );
}

class ClientesViewModel extends StateNotifier<ClientesState> {
  final ClientesRepository _repo;
  String? _asesorId;

  ClientesViewModel(this._repo) : super(const ClientesState());

  Future<void> cargar(String asesorId) async {
    _asesorId = asesorId;
    state = state.copyWith(status: ClientesStatus.loading, limpiarError: true);
    try {
      final items = await _repo.listar(asesorId);
      state = state.copyWith(status: ClientesStatus.ready, items: items, filtered: items);
    } catch (e) {
      state = state.copyWith(status: ClientesStatus.error, error: 'Error al cargar clientes.');
    }
  }

  void buscar(String query) {
    final filtered = state.items.where((c) =>
      c.nombre.toLowerCase().contains(query.toLowerCase()) ||
      c.dni.contains(query)).toList();
    state = state.copyWith(query: query, filtered: filtered);
  }

  Future<bool> crear(Cliente cliente) async {
    state = state.copyWith(status: ClientesStatus.saving);
    try {
      await _repo.crear(cliente);
      if (_asesorId != null) await cargar(_asesorId!);
      return true;
    } catch (e) {
      state = state.copyWith(status: ClientesStatus.ready, error: 'Error al crear cliente.');
      return false;
    }
  }

  Future<void> eliminar(String id) async {
    await _repo.eliminar(id);
    if (_asesorId != null) await cargar(_asesorId!);
  }
}

final clientesViewModelProvider = StateNotifierProvider<ClientesViewModel, ClientesState>((ref) {
  return ClientesViewModel(ref.watch(clientesRepositoryProvider));
});
