import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../storage/local_db.dart';
import 'api_client.dart';
import 'network_monitor.dart';

class SyncItem {
  final String id;
  final String tipo;
  final String entidadId;
  final String accion;
  final Map<String, dynamic>? datos;
  final int intentos;
  final String? error;
  final String createdAt;

  SyncItem({
    required this.id, required this.tipo, required this.entidadId,
    required this.accion, this.datos, this.intentos = 0, this.error,
    required this.createdAt,
  });

  factory SyncItem.fromMap(Map<String, dynamic> m) => SyncItem(
    id: m['id'] as String? ?? '',
    tipo: m['tipo'] as String? ?? '',
    entidadId: m['entidad_id'] as String? ?? '',
    accion: m['accion'] as String? ?? '',
    datos: m['datos_json'] != null ? jsonDecode(m['datos_json'] as String) as Map<String, dynamic> : null,
    intentos: (m['intentos'] as num?)?.toInt() ?? 0,
    error: m['error'] as String?,
    createdAt: m['created_at'] as String? ?? '',
  );

  Map<String, Object?> toMap() => {
    'id': id, 'tipo': tipo, 'entidad_id': entidadId, 'accion': accion,
    'datos_json': datos != null ? jsonEncode(datos) : null,
    'intentos': intentos, 'error': error, 'created_at': createdAt,
  };
}

class SyncService {
  final ApiClient _api;
  final NetworkMonitor _network;
  final LocalDb _db;
  static const int _maxIntentos = 5;

  SyncService(this._api, this._network, [LocalDb? db]) : _db = db ?? LocalDb.instance;

  Future<void> encolar(String tipo, String entidadId, String accion, {Map<String, dynamic>? datos}) async {
    final d = await _db.database;
    await d.insert('sync_queue', SyncItem(
      id: const Uuid().v4(), tipo: tipo, entidadId: entidadId,
      accion: accion, datos: datos, createdAt: DateTime.now().toIso8601String(),
    ).toMap());
  }

  Future<int> pendientes() async {
    final d = await _db.database;
    return Sqflite.firstIntValue(
      await d.rawQuery('SELECT COUNT(*) FROM sync_queue'),
    ) ?? 0;
  }

  Future<List<SyncItem>> listar() async {
    final d = await _db.database;
    final rows = await d.query('sync_queue', orderBy: 'created_at ASC');
    return rows.map(SyncItem.fromMap).toList();
  }

  Future<int> sincronizar() async {
    if (!await _network.isOnline) return 0;
    final d = await _db.database;
    final items = await d.query('sync_queue', orderBy: 'created_at ASC');
    var ok = 0;

    for (final row in items) {
      final item = SyncItem.fromMap(row);
      if (item.intentos >= _maxIntentos) {
        await d.delete('sync_queue', where: 'id = ?', whereArgs: [item.id]);
        continue;
      }
      try {
        if (item.tipo == 'cliente' && item.accion == 'create') {
          await _api.post('/clientes', item.datos ?? {});
        } else if (item.tipo == 'credito' && item.accion == 'create') {
          await _api.post('/creditos/solicitud', item.datos ?? {});
        } else if (item.tipo == 'solicitud' && item.accion == 'create') {
          await _api.post('/solicitudes', item.datos ?? {});
        } else if (item.tipo == 'sync-db' && item.accion == 'push') {
          await _api.post('/sync-db/outbox/push', {});
        } else if (item.tipo == 'sync-db' && item.accion == 'pull') {
          await _api.post('/sync-db/pull', {});
        }
        await d.delete('sync_queue', where: 'id = ?', whereArgs: [item.id]);
        ok++;
      } catch (e) {
        await d.update('sync_queue', {
          'intentos': item.intentos + 1,
          'error': e.toString(),
        }, where: 'id = ?', whereArgs: [item.id]);
      }
    }
    return ok;
  }

  Future<void> limpiarErrores() async {
    final d = await _db.database;
    await d.delete('sync_queue', where: 'intentos >= ?', whereArgs: [_maxIntentos]);
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(ref.watch(apiClientProvider), ref.watch(networkMonitorProvider));
});

final syncPendientesProvider = StreamProvider.autoDispose<int>((ref) async* {
  final service = ref.watch(syncServiceProvider);
  while (true) {
    yield await service.pendientes();
    await Future.delayed(const Duration(seconds: 5));
  }
});
