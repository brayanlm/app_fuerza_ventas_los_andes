import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/network/sync_service.dart';
import '../../../core/storage/local_db.dart';
import '../domain/credito_model.dart';
import 'credito_remote_datasource.dart';

class CreditosLocalRepository {
  final CreditoRemoteDataSource _remote;
  final LocalDb _db;
  final NetworkMonitor _network;
  final SyncService _sync;

  CreditosLocalRepository(this._remote, this._db, this._network, this._sync);

  Future<List<CreditoItem>> listar(String asesorId) async {
    if (await _network.isOnline) {
      try {
        final items = await _remote.listar();
        final d = await _db.database;
        final batch = d.batch();
        for (final c in items) {
          batch.insert('creditos', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
        return items;
      } catch (_) {}
    }
    final d = await _db.database;
    final rows = await d.query('creditos', where: 'asesor_id = ?', whereArgs: [asesorId],
        orderBy: 'created_at DESC');
    return rows.map(CreditoItem.fromMap).toList();
  }

  Future<CreditoItem> crearLocal(CreditoItem credito) async {
    final d = await _db.database;
    await d.insert('creditos', credito.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    return credito;
  }

  Future<void> sincronizarCreacion(CreditoItem credito) async {
    if (await _network.isOnline) {
      try {
        await _remote.solicitar(credito.toJson());
        final d = await _db.database;
        await d.update('creditos', {'pendiente_sync': 0, 'estado': 'PENDIENTE'},
            where: 'id = ?', whereArgs: [credito.id]);
      } catch (_) {
        await _sync.encolar('credito', credito.id, 'create', datos: credito.toJson());
      }
    } else {
      await _sync.encolar('credito', credito.id, 'create', datos: credito.toJson());
    }
  }
}

final creditosLocalRepositoryProvider = Provider<CreditosLocalRepository>((ref) {
  return CreditosLocalRepository(
    ref.watch(creditoRemoteDataSourceProvider),
    LocalDb.instance,
    ref.watch(networkMonitorProvider),
    ref.watch(syncServiceProvider),
  );
});
