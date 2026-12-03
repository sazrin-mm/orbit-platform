import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import 'window_launcher/window_launcher.dart';

/// Reusable service for launching and managing clean, dedicated Presentation Windows
/// for committee papers, master agendas, paper bundles, and meeting minutes.
class PresentationWindowService {
  /// Opens a dedicated, clean Presentation Window for the specified document.
  /// 
  /// Handles popup blockers gracefully with clear user guidance and fallback actions.
  static void openPresentationWindow(
    BuildContext context, {
    required String type,
    required String documentId,
    String? version,
    String? cycleCode,
    String? faculty,
    bool? isAdmin,
    VoidCallback? onDirectFallback,
  }) {
    final queryParams = <String, String>{
      'type': type,
      'id': documentId,
    };
    if (version != null) {
      queryParams['v'] = version;
    }
    if (cycleCode != null) {
      queryParams['cycle'] = cycleCode;
    }
    if (faculty != null && faculty.isNotEmpty) {
      queryParams['faculty'] = faculty;
    }
    if (isAdmin != null) {
      queryParams['admin'] = isAdmin.toString();
    }

    final queryString = Uri(queryParameters: queryParams).query;
    final presentationRoute = 'presentation?$queryString';

    if (kIsWeb) {
      const windowFeatures =
          'width=1280,height=850,menubar=no,toolbar=no,location=no,status=no,resizable=yes,scrollbars=yes';
      final normalizedCycle = (cycleCode ?? 'PGC_09_2026')
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9]'), '_');
      final facCode = (faculty != null && faculty.isNotEmpty)
          ? faculty.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '_')
          : 'ALL';
      final windowName = 'ORBIT_PGC_PRESENTATION_${facCode}_$normalizedCycle';

      final success = launchWebWindow(presentationRoute, windowName, windowFeatures);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.tv_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Presentation Window launched. Ready for screen-sharing.',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              ],
            ),
            backgroundColor: OrbitColors.blueHorizon,
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        _showPopupBlockedNotification(context, onDirectFallback);
      }
    } else {
      // Non-web or direct fallback
      if (onDirectFallback != null) {
        onDirectFallback();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Presentation view ready for secondary screen.'),
            backgroundColor: OrbitColors.blueHorizon,
          ),
        );
      }
    }
  }

  static void _showPopupBlockedNotification(
    BuildContext context,
    VoidCallback? onDirectFallback,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18),
                SizedBox(width: 8),
                Text(
                  'Presentation Window Pop-up Blocked',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              'Your browser blocked the presentation window. Please allow pop-ups for this site to enable secondary monitor presentation, or open in the active tab.',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        action: onDirectFallback != null
            ? SnackBarAction(
                label: 'Open Here',
                textColor: OrbitColors.tealIlluminate,
                onPressed: onDirectFallback,
              )
            : null,
      ),
    );
  }
}
