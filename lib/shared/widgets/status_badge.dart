import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.estado(String estado) {
    switch (estado) {
      case 'APROBADO':
      case 'DESEMBOLSADO':
        return StatusBadge(label: estado, color: AppColors.success, icon: Icons.check_circle);
      case 'EN_EVALUACION':
        return StatusBadge(label: 'En evaluación', color: AppColors.info, icon: Icons.search);
      case 'RECHAZADO':
        return StatusBadge(label: 'Rechazado', color: AppColors.danger, icon: Icons.cancel);
      case 'PENDIENTE':
        return StatusBadge(label: 'Pendiente', color: AppColors.warning, icon: Icons.schedule);
      default:
        return StatusBadge(label: estado, color: AppColors.neutral);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              )),
        ],
      ),
    );
  }
}
