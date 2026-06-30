import 'dart:math' as math;

/// Resultado de la simulacion de un credito.
class SimulacionCredito {
  final double cuotaMensual;
  final double totalPagar;
  final double costoFinanciero;
  final double teaReferencial;
  final double teaAplicada;

  const SimulacionCredito({
    required this.cuotaMensual,
    required this.totalPagar,
    required this.costoFinanciero,
    required this.teaReferencial,
    required this.teaAplicada,
  });
}

/// Ajusta la TEA segun el score crediticio (0-100).
double _ajustarTasa(double tea, int? score) {
  if (score == null) return tea;
  double t;
  if (score >= 80) {
    t = tea - 0.07;
  } else if (score >= 60) {
    t = tea - 0.03;
  } else if (score >= 40) {
    t = tea + 0.02;
  } else {
    t = tea + 0.06;
  }
  if (t < 0.05) t = 0.05;
  if (t > 0.50) t = 0.50;
  return t;
}

/// Simulador de cuota con amortizacion francesa (RF-47). Sincrono, sin red.
class Simulador {
  Simulador._();

  /// [teaPorcentaje] en porcentaje (p. ej. 40 = 40%).
  /// [score] opcional para ajustar tasa (0-100).
  static SimulacionCredito calcular({
    required double monto,
    required int plazoMeses,
    double teaPorcentaje = 40,
    int? score,
  }) {
    if (monto <= 0 || plazoMeses <= 0) {
      return SimulacionCredito(
        cuotaMensual: 0,
        totalPagar: 0,
        costoFinanciero: 0,
        teaReferencial: teaPorcentaje,
        teaAplicada: teaPorcentaje / 100.0,
      );
    }
    final teaBase = teaPorcentaje / 100.0;
    final teaAplicada = _ajustarTasa(teaBase, score);
    // Tasa mensual equivalente = (1 + TEA)^(1/12) - 1
    final tm = math.pow(1 + teaAplicada, 1 / 12) - 1;
    // Cuota = Monto * tm / (1 - (1 + tm)^(-plazo))
    final cuota = tm == 0
        ? monto / plazoMeses
        : monto * tm / (1 - math.pow(1 + tm, -plazoMeses));
    final total = cuota * plazoMeses;
    return SimulacionCredito(
      cuotaMensual: cuota,
      totalPagar: total,
      costoFinanciero: total - monto,
      teaReferencial: teaPorcentaje,
      teaAplicada: teaAplicada,
    );
  }
}
