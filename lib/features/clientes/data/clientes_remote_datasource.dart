import '../../../core/network/api_client.dart';
import '../domain/cliente_model.dart';

class ClientesRemoteDataSource {
  final ApiClient _api;
  ClientesRemoteDataSource(this._api);

  Future<List<Cliente>> listar() async {
    final data = await _api.get('/clientes');
    final items = data is List ? data : (data['items'] as List);
    return items.map((e) => Cliente.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Cliente> crear(Map<String, dynamic> body) async {
    final data = await _api.post('/clientes', body);
    return Cliente.fromJson(data as Map<String, dynamic>);
  }
}
