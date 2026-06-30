class Cliente {
  final String id;
  final String nombre;
  final String dni;
  final String direccion;
  final String telefono;
  final double ingresoMensual;
  final String? asesorId;
  final bool pendienteSync;
  final String? createdAt;
  final String? updatedAt;

  const Cliente({
    required this.id, required this.nombre, required this.dni,
    this.direccion = '', this.telefono = '', this.ingresoMensual = 0,
    this.asesorId, this.pendienteSync = false,
    this.createdAt, this.updatedAt,
  });

  factory Cliente.fromJson(Map<String, dynamic> json) => Cliente(
    id: json['id'] as String? ?? '',
    nombre: json['nombre'] as String? ?? '',
    dni: json['dni'] as String? ?? '',
    direccion: json['direccion'] as String? ?? '',
    telefono: json['telefono'] as String? ?? '',
    ingresoMensual: (json['ingreso_mensual'] as num?)?.toDouble() ?? 0,
    asesorId: json['asesor_id'] as String?,
    pendienteSync: false,
    createdAt: json['created_at'] as String?,
    updatedAt: json['updated_at'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'nombre': nombre, 'dni': dni, 'direccion': direccion,
    'telefono': telefono, 'ingreso_mensual': ingresoMensual,
    'asesor_id': asesorId,
  };

  factory Cliente.fromMap(Map<String, dynamic> m) => Cliente(
    id: m['id'] as String? ?? '',
    nombre: m['nombre'] as String? ?? '',
    dni: m['dni'] as String? ?? '',
    direccion: m['direccion'] as String? ?? '',
    telefono: m['telefono'] as String? ?? '',
    ingresoMensual: (m['ingreso_mensual'] as num?)?.toDouble() ?? 0,
    asesorId: m['asesor_id'] as String?,
    pendienteSync: (m['pendiente_sync'] as int?) == 1,
    createdAt: m['created_at'] as String?,
    updatedAt: m['updated_at'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id, 'nombre': nombre, 'dni': dni, 'direccion': direccion,
    'telefono': telefono, 'ingreso_mensual': ingresoMensual,
    'asesor_id': asesorId, 'pendiente_sync': pendienteSync ? 1 : 0,
    'created_at': createdAt, 'updated_at': updatedAt,
  };

  Cliente copyWith({String? nombre, String? dni, String? direccion, String? telefono, double? ingresoMensual, bool? pendienteSync}) => Cliente(
    id: id, nombre: nombre ?? this.nombre, dni: dni ?? this.dni,
    direccion: direccion ?? this.direccion, telefono: telefono ?? this.telefono,
    ingresoMensual: ingresoMensual ?? this.ingresoMensual,
    asesorId: asesorId, pendienteSync: pendienteSync ?? this.pendienteSync,
    createdAt: createdAt, updatedAt: DateTime.now().toIso8601String(),
  );
}
