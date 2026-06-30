import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/network/sync_service.dart';
import '../../../core/storage/local_db.dart';
import '../domain/cliente_model.dart';
import 'clientes_remote_datasource.dart';

class ClientesRepository {
  final ClientesRemoteDataSource _remote;
  final LocalDb _db;
  final NetworkMonitor _network;
  final SyncService _sync;

  ClientesRepository(this._remote, this._db, this._network, this._sync);

  Future<List<Cliente>> listar(String asesorId) async {
    if (await _network.isOnline) {
      try {
        final items = await _remote.listar();
        final d = await _db.database;
        final batch = d.batch();
        for (final c in items) {
          batch.insert('clientes', c.copyWith(pendienteSync: false).toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
        return items;
      } catch (_) {}
    }
    final d = await _db.database;
    final rows = await d.query('clientes', where: 'asesor_id = ?', whereArgs: [asesorId],
        orderBy: 'created_at DESC');
    return rows.map(Cliente.fromMap).toList();
  }

  Future<int> contar(String asesorId) async {
    final d = await _db.database;
    return Sqflite.firstIntValue(
      await d.rawQuery('SELECT COUNT(*) FROM clientes WHERE asesor_id = ?', [asesorId]),
    ) ?? 0;
  }

  Future<Cliente> crear(Cliente cliente) async {
    final d = await _db.database;
    await d.insert('clientes', cliente.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    if (await _network.isOnline) {
      try {
        final creado = await _remote.crear(cliente.toJson());
        await d.update('clientes', {'pendiente_sync': 0}, where: 'id = ?', whereArgs: [cliente.id]);
        return creado;
      } catch (_) {
        await _sync.encolar('cliente', cliente.id, 'create', datos: cliente.toJson());
      }
    } else {
      await _sync.encolar('cliente', cliente.id, 'create', datos: cliente.toJson());
    }
    return cliente;
  }

  Future<void> eliminar(String id) async {
    final d = await _db.database;
    await d.delete('clientes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Cliente>> buscar(String asesorId, String query) async {
    final d = await _db.database;
    final q = '%$query%';
    final rows = await d.query('clientes',
      where: 'asesor_id = ? AND (nombre LIKE ? OR dni LIKE ?)',
      whereArgs: [asesorId, q, q], orderBy: 'nombre ASC');
    return rows.map(Cliente.fromMap).toList();
  }
}

final clientesRemoteDataSourceProvider = Provider<ClientesRemoteDataSource>((ref) {
  return ClientesRemoteDataSource(ref.watch(apiClientProvider));
});

final clientesRepositoryProvider = Provider<ClientesRepository>((ref) {
  return ClientesRepository(
    ref.watch(clientesRemoteDataSourceProvider),
    LocalDb.instance,
    ref.watch(networkMonitorProvider),
    ref.watch(syncServiceProvider),
  );
});
