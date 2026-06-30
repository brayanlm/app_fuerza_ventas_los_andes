import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/credito_model.dart';

class CreditoRemoteDataSource {
  final ApiClient _api;
  CreditoRemoteDataSource(this._api);

  Future<List<CreditoItem>> listar() async {
    final data = await _api.get('/creditos');
    return (data as List)
        .map((e) => CreditoItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CreditoItem> obtener(String id) async {
    final data = await _api.get('/creditos/$id');
    return CreditoItem.fromJson(data as Map<String, dynamic>);
  }

  Future<CreditoItem> solicitar(Map<String, dynamic> body) async {
    final data = await _api.post('/creditos/solicitud', body);
    return CreditoItem.fromJson(data as Map<String, dynamic>);
  }
}

final creditoRemoteDataSourceProvider = Provider<CreditoRemoteDataSource>((ref) {
  return CreditoRemoteDataSource(ref.watch(apiClientProvider));
});
