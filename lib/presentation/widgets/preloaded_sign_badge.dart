import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Insignia compacta `P` para identificar señas precargadas del banco base.
class PreloadedSignBadge extends StatelessWidget {
  final bool compact;

  const PreloadedSignBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Seña precargada del banco base (desactivable en Configuración)',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 5 : 6,
          vertical: compact ? 1.5 : 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.guideViolet.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: AppColors.guideViolet.withValues(alpha: 0.55),
          ),
        ),
        child: Text(
          'P',
          style: TextStyle(
            color: AppColors.guideViolet,
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
