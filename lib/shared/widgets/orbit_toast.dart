import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';

enum OrbitToastType {
  info,
  success,
  warning,
  error,
}

class OrbitToast {
  OrbitToast._();

  static void show(
    BuildContext context, {
    required String message,
    OrbitToastType type = OrbitToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    Color bg;
    IconData icon;

    switch (type) {
      case OrbitToastType.success:
        bg = const Color(0xFF065F46); // emerald dark
        icon = Icons.check_circle_outline;
        break;
      case OrbitToastType.warning:
        bg = const Color(0xFF92400E); // amber dark
        icon = Icons.warning_amber_rounded;
        break;
      case OrbitToastType.error:
        bg = OrbitColors.error;
        icon = Icons.error_outline;
        break;
      case OrbitToastType.info:
      default:
        bg = OrbitColors.blueHorizon;
        icon = Icons.info_outline;
        break;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: duration,
      ),
    );
  }
}
