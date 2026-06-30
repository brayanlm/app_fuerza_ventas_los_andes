import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/credito_model.dart';
import 'credito_remote_datasource.dart';

class CreditoRepository {
  final CreditoRemoteDataSource _remote;
  CreditoRepository(this._remote);

  Future<List<CreditoItem>> listar() => _remote.listar();

  Future<CreditoItem> obtener(String id) => _remote.obtener(id);

  Future<CreditoItem> solicitar(Map<String, dynamic> body) =>
      _remote.solicitar(body);
}

final creditoRemoteDataSourceProvider =
    Provider<CreditoRemoteDataSource>((ref) {
  return CreditoRemoteDataSource(ref.watch(apiClientProvider));
});

final creditoRepositoryProvider = Provider<CreditoRepository>((ref) {
  return CreditoRepository(ref.watch(creditoRemoteDataSourceProvider));
});
