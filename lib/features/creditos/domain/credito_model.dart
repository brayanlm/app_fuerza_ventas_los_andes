class CreditoItem {
  final String id;
  final String? clienteId;
  final String clienteNombre;
  final double monto;
  final int plazoMeses;
  final String? tipoCredito;
  final String estado;
  final int? score;
  final double? ratioCuotaIngreso;
  final double? cuotaEstimada;
  final String? motivoRechazo;
  final String? asesorId;
  final String? destino;
  final double? ingresoCliente;
  final bool pendienteSync;
  final String? createdAt;
  final String? updatedAt;

  const CreditoItem({
    required this.id, this.clienteId, this.clienteNombre = '',
    this.monto = 0, this.plazoMeses = 0, this.tipoCredito,
    this.estado = 'PENDIENTE', this.score, this.ratioCuotaIngreso,
    this.cuotaEstimada, this.motivoRechazo, this.asesorId, this.destino,
    this.ingresoCliente, this.pendienteSync = false, this.createdAt, this.updatedAt,
  });

  factory CreditoItem.fromJson(Map<String, dynamic> json) => CreditoItem(
    id: json['id'] as String? ?? '',
    clienteId: json['cliente_id'] as String?,
    clienteNombre: json['cliente_nombre'] as String? ?? '',
    monto: (json['monto'] as num?)?.toDouble() ?? 0,
    plazoMeses: (json['plazo_meses'] as num?)?.toInt() ?? 0,
    tipoCredito: json['tipo_credito'] as String?,
    estado: json['estado'] as String? ?? 'PENDIENTE',
    score: (json['score'] as num?)?.toInt(),
    ratioCuotaIngreso: (json['ratio_cuota_ingreso'] as num?)?.toDouble(),
    cuotaEstimada: (json['cuota_estimada'] as num?)?.toDouble(),
    motivoRechazo: json['motivo_rechazo'] as String?,
    asesorId: json['asesor_id'] as String?,
    destino: json['destino'] as String?,
    ingresoCliente: (json['ingreso_cliente'] as num?)?.toDouble(),
    createdAt: json['created_at'] as String?,
    updatedAt: json['updated_at'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'cliente_id': clienteId, 'cliente_nombre': clienteNombre,
    'monto': monto, 'plazo_meses': plazoMeses, 'tipo_credito': tipoCredito,
    'estado': estado, 'asesor_id': asesorId, 'destino': destino,
    'ingreso_cliente': ingresoCliente,
  };

  factory CreditoItem.fromMap(Map<String, dynamic> m) => CreditoItem(
    id: m['id'] as String? ?? '',
    clienteId: m['cliente_id'] as String?,
    clienteNombre: m['cliente_nombre'] as String? ?? '',
    monto: (m['monto'] as num?)?.toDouble() ?? 0,
    plazoMeses: (m['plazo_meses'] as num?)?.toInt() ?? 0,
    tipoCredito: m['tipo_credito'] as String?,
    estado: m['estado'] as String? ?? 'PENDIENTE',
    score: (m['score'] as num?)?.toInt(),
    ratioCuotaIngreso: (m['ratio_cuota_ingreso'] as num?)?.toDouble(),
    cuotaEstimada: (m['cuota_estimada'] as num?)?.toDouble(),
    motivoRechazo: m['motivo_rechazo'] as String?,
    asesorId: m['asesor_id'] as String?,
    destino: m['destino'] as String?,
    ingresoCliente: (m['ingreso_cliente'] as num?)?.toDouble(),
    pendienteSync: (m['pendiente_sync'] as int?) == 1,
    createdAt: m['created_at'] as String?,
    updatedAt: m['updated_at'] as String?,
  );

  Map<String, Object?> toMap() => {
    'id': id, 'cliente_id': clienteId, 'cliente_nombre': clienteNombre,
    'monto': monto, 'plazo_meses': plazoMeses, 'tipo_credito': tipoCredito,
    'estado': estado, 'score': score, 'ratio_cuota_ingreso': ratioCuotaIngreso,
    'cuota_estimada': cuotaEstimada, 'motivo_rechazo': motivoRechazo,
    'asesor_id': asesorId, 'destino': destino, 'ingreso_cliente': ingresoCliente,
    'pendiente_sync': pendienteSync ? 1 : 0, 'created_at': createdAt, 'updated_at': updatedAt,
  };

  String get estadoLabel {
    switch (estado) {
      case 'EN_EVALUACION': return 'En evaluacion';
      case 'APROBADO': return 'Aprobado';
      case 'DESEMBOLSADO': return 'Desembolsado';
      case 'RECHAZADO': return 'Rechazado';
      default: return 'Pendiente';
    }
  }
}

class PreEvaluacionResult {
  final double cuotaEstimada;
  final double ratioCuotaIngreso;
  final String riesgo; // 'bajo', 'medio', 'alto'
  final int score;

  PreEvaluacionResult({
    required this.cuotaEstimada, required this.ratioCuotaIngreso,
    required this.riesgo, required this.score,
  });

  factory PreEvaluacionResult.calcular(double monto, int plazoMeses, double ingreso) {
    const tea = 0.12;
    final tem = (1 + tea) * (1 / 12) - 1;
    final factor = (tem * (1 + tem) * plazoMeses) / ((1 + tem) * plazoMeses - 1);
    final cuota = monto * factor;
    final ratio = ingreso > 0 ? cuota / ingreso : 1.0;

    int score = 100;
    if (ratio > 0.30) score -= 20;
    if (ratio > 0.35) score -= 15;
    if (monto / ingreso > 6) score -= 15;
    if (plazoMeses > 60) score -= 10;
    if (plazoMeses <= 12) score += 10;
    score = score.clamp(0, 100);

    final riesgo = ratio > 0.40 ? 'alto' : (ratio > 0.30 ? 'medio' : 'bajo');

    return PreEvaluacionResult(
      cuotaEstimada: cuota, ratioCuotaIngreso: ratio,
      riesgo: riesgo, score: score,
    );
  }
}
