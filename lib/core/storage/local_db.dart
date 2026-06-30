import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  static const int _version = 5;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'banco_los_andes.db');
    return openDatabase(path, version: _version, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''CREATE TABLE cartera_cache (
      id TEXT PRIMARY KEY, asesor_id TEXT, cliente_id TEXT, cliente_nombre TEXT,
      documento TEXT, tipo_gestion TEXT, prioridad TEXT, score_prioridad INTEGER,
      monto_credito REAL, estado_visita TEXT, orden_manual INTEGER, fecha_asignacion TEXT)''');
    await db.execute('''CREATE TABLE visitas_pendientes (
      id TEXT PRIMARY KEY, cartera_id TEXT, resultado TEXT, observacion TEXT,
      timestamp_visita TEXT, lat REAL, lng REAL, pendiente_sync INTEGER DEFAULT 1)''');
    await db.execute('''CREATE TABLE solicitudes_borrador (
      id TEXT PRIMARY KEY, cliente_id TEXT, cliente_nombre TEXT, paso_actual INTEGER,
      datos_json TEXT, monto_solicitado REAL, asesor_id TEXT, updated_at INTEGER)''');
    await db.execute('''CREATE TABLE clientes_desertores (
      id TEXT PRIMARY KEY, asesor_id TEXT, cliente_nombre TEXT, documento TEXT,
      motivo TEXT, institucion_migro TEXT, probabilidad_retorno TEXT,
      observaciones TEXT, pendiente_sync INTEGER DEFAULT 1, created_at INTEGER)''');
    await _crearTablasV4(db);
    await _crearTablasV5(db);
  }

  Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    if (oldV < 4) await _crearTablasV4(db);
    if (oldV < 5) await _crearTablasV5(db);
  }

  Future<void> _crearTablasV4(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS clientes (
      id TEXT PRIMARY KEY, nombre TEXT NOT NULL, dni TEXT NOT NULL,
      direccion TEXT, telefono TEXT, ingreso_mensual REAL DEFAULT 0,
      asesor_id TEXT, pendiente_sync INTEGER DEFAULT 1,
      created_at TEXT, updated_at TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS creditos (
      id TEXT PRIMARY KEY, cliente_id TEXT, cliente_nombre TEXT,
      monto REAL, plazo_meses INTEGER, tipo_credito TEXT,
      estado TEXT DEFAULT 'PENDIENTE', score INTEGER,
      ratio_cuota_ingreso REAL, cuota_estimada REAL,
      motivo_rechazo TEXT, asesor_id TEXT, destino TEXT,
      ingreso_cliente REAL, pendiente_sync INTEGER DEFAULT 1,
      created_at TEXT, updated_at TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS sync_queue (
      id TEXT PRIMARY KEY, tipo TEXT NOT NULL, entidad_id TEXT NOT NULL,
      accion TEXT NOT NULL, datos_json TEXT, intentos INTEGER DEFAULT 0,
      error TEXT, created_at TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS actividades (
      id TEXT PRIMARY KEY, tipo TEXT NOT NULL, descripcion TEXT,
      asesor_id TEXT, timestamp TEXT, sincronizado INTEGER DEFAULT 0)''');
  }

  /// Espejo local de las tablas cr_* del backend bd_core_mobile (v5).
  Future<void> _crearTablasV5(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_cliente (
      id TEXT PRIMARY KEY, numero_documento TEXT, tipo_documento TEXT,
      nombres TEXT, apellidos TEXT, telefono TEXT, direccion TEXT,
      correo TEXT, fecha_nacimiento TEXT, estado_civil TEXT,
      grado_instruccion TEXT, actividad_economica_id TEXT,
      ingreso_mensual REAL, patrimonio_estimado REAL,
      tiene_conyuge INTEGER DEFAULT 0, conyuge_json TEXT,
      tipo_negocio TEXT, nombre_negocio TEXT,
      calificacion_sbs TEXT, fecha_creacion TEXT, fecha_actualizacion TEXT,
      pendiente_sync INTEGER DEFAULT 1, asesor_id TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_credito (
      id TEXT PRIMARY KEY, cliente_id TEXT, asesor_id TEXT,
      solicitud_id TEXT, monto REAL, plazo_meses INTEGER, tasa REAL,
      ingreso_cliente REAL, cuota_estimada REAL, ratio_cuota_ingreso REAL,
      estado TEXT DEFAULT 'PENDIENTE', score INTEGER,
      motivo_rechazo TEXT, destino TEXT, dias_mora INTEGER DEFAULT 0,
      fecha_creacion TEXT, fecha_evaluacion TEXT,
      fecha_aprobacion TEXT, fecha_desembolso TEXT,
      pendiente_sync INTEGER DEFAULT 1,
      FOREIGN KEY (cliente_id) REFERENCES cr_cliente(id))''');
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_cronograma_pago (
      id TEXT PRIMARY KEY, credito_id TEXT, cuota_nro INTEGER,
      fecha_vencimiento TEXT, monto_cuota REAL, capital REAL,
      interes REAL, saldo REAL, estado TEXT DEFAULT 'pendiente',
      dias_mora INTEGER DEFAULT 0, fecha_pago TEXT,
      FOREIGN KEY (credito_id) REFERENCES cr_credito(id))''');
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_solicitud_credito (
      id TEXT PRIMARY KEY, cliente_id TEXT, asesor_id TEXT,
      monto REAL, plazo_meses INTEGER, tasa_sugerida REAL,
      ingreso_cliente REAL, cuota_estimada REAL, ratio_cuota_ingreso REAL,
      destino TEXT, estado TEXT DEFAULT 'PENDIENTE',
      canal TEXT DEFAULT 'asesor', observacion TEXT,
      fecha_creacion TEXT, fecha_aprobacion TEXT,
      pendiente_sync INTEGER DEFAULT 1,
      FOREIGN KEY (cliente_id) REFERENCES cr_cliente(id))''');
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_notificacion (
      id TEXT PRIMARY KEY, cliente_id TEXT, titulo TEXT,
      mensaje TEXT, tipo TEXT, leido INTEGER DEFAULT 0,
      fecha_creacion TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS cr_asesor (
      id TEXT PRIMARY KEY, codigo_empleado TEXT, nombres TEXT,
      apellidos TEXT, email TEXT, telefono TEXT,
      perfil TEXT DEFAULT 'ASESOR', agencia_id TEXT,
      activo INTEGER DEFAULT 1, fecha_creacion TEXT)''');
  }

  Future<int> contarPendientesSync() async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM visitas_pendientes WHERE pendiente_sync = 1');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> limpiarCacheSesion() async {
    final db = await database;
    await db.delete('cartera_cache');
  }
}
