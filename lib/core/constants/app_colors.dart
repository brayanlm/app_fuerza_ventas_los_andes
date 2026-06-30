import 'package:flutter/material.dart';

/// Paleta de marca — Banco de los Andes.
/// Colores celeste/light modernos.
class AppColors {
  AppColors._();

  // Marca principal (celeste / azul claro)
  static const Color primary = Color(0xFF00CBFF);
  static const Color primaryDark = Color(0xFF008EFF);
  static const Color secondary = Color(0xFF4FC3F7);
  static const Color accent = Color(0xFF00BCD4);

  /// Degradado de marca: azul profundo -> celeste
  static const List<Color> brandGradient = [
    Color(0xFF008EFF),
    Color(0xFF00CBFF),
    Color(0xFF4FC3F7),
  ];

  // Superficies
  static const Color background = Color(0xFFF0F7FF);
  static const Color surface = Colors.white;
  static const Color visitedTile = Color(0xFFE0E0E0);

  // Texto
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color onPrimary = Colors.white;

  // Estados / semaforo
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);
  static const Color neutral = Color(0xFF8D7B81);

  // Tipos de gestion de cartera (RF-10) — semanticos
  static const Color renovacion = Color(0xFF1976D2);
  static const Color ampliacion = Color(0xFF388E3C);
  static const Color nuevaSolicitud = Color(0xFFF57C00);
  static const Color seguimiento = Color(0xFF757575);
  static const Color recuperacionMora = Color(0xFFD32F2F);
  static const Color desertor = Color(0xFF7B1FA2);

  // Prioridad
  static const Color prioridadAlta = recuperacionMora;
  static const Color prioridadMedia = warning;
  static const Color prioridadNormal = success;

  // Estados evaluación
  static const Color evaluacion = Color(0xFF7B1FA2);
}
