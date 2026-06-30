import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/storage/local_db.dart';
import '../domain/actividad_model.dart';

class HistorialRepository {
  final LocalDb _db;
  HistorialRepository(this._db);

  Future<void> registrar(String tipo, String descripcion, String asesorId) async {
    final d = await _db.database;
    await d.insert('actividades', Actividad(
      id: const Uuid().v4(), tipo: tipo, descripcion: descripcion,
      asesorId: asesorId, timestamp: DateTime.now().toIso8601String(),
    ).toMap());
  }

  Future<List<Actividad>> listar(String asesorId) async {
    final d = await _db.database;
    final rows = await d.query('actividades', where: 'asesor_id = ?', whereArgs: [asesorId],
        orderBy: 'timestamp DESC', limit: 50);
    return rows.map(Actividad.fromMap).toList();
  }
}

final historialRepositoryProvider = Provider<HistorialRepository>((ref) {
  return HistorialRepository(LocalDb.instance);
});
