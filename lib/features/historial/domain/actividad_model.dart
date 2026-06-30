class Actividad {
  final String id;
  final String tipo;
  final String descripcion;
  final String? asesorId;
  final String timestamp;
  final bool sincronizado;

  const Actividad({
    required this.id, required this.tipo, required this.descripcion,
    this.asesorId, required this.timestamp, this.sincronizado = false,
  });

  factory Actividad.fromMap(Map<String, dynamic> m) => Actividad(
    id: m['id'] as String? ?? '',
    tipo: m['tipo'] as String? ?? '',
    descripcion: m['descripcion'] as String? ?? '',
    asesorId: m['asesor_id'] as String?,
    timestamp: m['timestamp'] as String? ?? '',
    sincronizado: (m['sincronizado'] as int?) == 1,
  );

  Map<String, Object?> toMap() => {
    'id': id, 'tipo': tipo, 'descripcion': descripcion,
    'asesor_id': asesorId, 'timestamp': timestamp,
    'sincronizado': sincronizado ? 1 : 0,
  };
}
