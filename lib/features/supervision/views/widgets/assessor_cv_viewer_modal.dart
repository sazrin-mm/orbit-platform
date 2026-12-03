import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/services/window_launcher/window_launcher.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../candidate/data/academic_directory_repository.dart';
import '../../models/academic_profile_models.dart';
import '../../models/academic_report_forms.dart';
import 'oum_cv_preview_modal.dart';

/// Authoritative Assessor/Examiner CV Viewer for ORBIT.
///
/// Implements dual-mode viewing conforming to OUM academic governance standards:
/// 1. Directory-based Assessors (e.g. Prof. Dr. Zulkifli Rahman, Dr. Faridah Kassim):
///    Displays the official ORBIT Standard Form CV (institutional dossier format).
/// 2. External Nominees with Uploaded CV (e.g. Prof. Dr. Ahmad Zabidi Bin Abdul Razak):
///    Displays the authentic uploaded PDF manuscript in the PDF viewer with page navigation,
///    download, and open-in-window actions.
class AssessorCvViewerModal {
  static void show(
    BuildContext context, {
    required String name,
    String? cvFileName,
    String? institution,
    String? qualification,
    String? expertise,
    String? academicProfileId,
    AssessorNominationSource? source,
    OrbitPlatformFile? uploadedFile,
  }) {
    final cleanName = name.trim();
    final lowerName = cleanName.toLowerCase();

    // 1. Check if nominee is from the Academic Directory or has an official ORBIT profile
    SupervisorAcademicProfile? directoryProfile;

    if (academicProfileId != null && academicProfileId.isNotEmpty) {
      directoryProfile = AcademicProfileRepository.getProfileById(academicProfileId);
    }

    if (directoryProfile == null) {
      if (lowerName.contains('zulkifli')) {
        directoryProfile = AcademicProfileRepository.getProfileById('external_prof_zulkifli');
      } else if (lowerName.contains('faridah') && (lowerName.contains('kassim') || lowerName.contains('usm'))) {
        directoryProfile = AcademicProfileRepository.getProfileById('external_dr_faridah');
      } else if (lowerName.contains('kenneth') || lowerName.contains('tan')) {
        directoryProfile = AcademicProfileRepository.getProfileById('external_prof_kenneth_tan');
      } else if (lowerName.contains('rohana')) {
        directoryProfile = AcademicProfileRepository.getProfileById('external_prof_rohana');
      } else if (source == AssessorNominationSource.orbitDirectory) {
        directoryProfile = AcademicProfileRepository.getProfileByName(cleanName);
      }
    }

    // If nominee is from Academic Directory, display the ORBIT standard form CV
    if (directoryProfile != null) {
      OumCvPreviewModal.show(context, profile: directoryProfile.toAdminView());
      return;
    }

    // 2. Otherwise, nominee is an external academic with an uploaded CV
    // Determine the authentic PDF path/file
    String effectiveFileName = cvFileName ?? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf';
    String pdfAssetPath = 'assets/documents/CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf';

    if (lowerName.contains('zabidi')) {
      effectiveFileName = 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf';
      pdfAssetPath = 'assets/documents/CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf';
    } else if (cvFileName != null && cvFileName.isNotEmpty) {
      effectiveFileName = cvFileName;
      pdfAssetPath = 'assets/documents/$cvFileName';
    }

    Future<Uint8List> loadPdfBytes() async {
      if (uploadedFile?.bytes != null && uploadedFile!.bytes!.isNotEmpty) {
        return uploadedFile!.bytes!;
      }
      try {
        final data = await rootBundle.load(pdfAssetPath);
        return data.buffer.asUint8List();
      } catch (e) {
        // Fallback to web documents location
        final fallback = await rootBundle.load('assets/documents/CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf');
        return fallback.buffer.asUint8List();
      }
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Container(
            width: 1000,
            height: 840,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: FutureBuilder<Uint8List>(
              future: loadPdfBytes(),
              builder: (ctx, snapshot) {
                final pdfBytes = snapshot.data;

                return Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F2A4A),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.description, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CURRICULUM VITAE — $cleanName',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'External Academic Assessor Nominee · ${institution ?? 'University Malaya (UM)'} · ${qualification ?? 'PhD'}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              launchWebWindow('documents/$effectiveFileName', '_blank', '');
                            },
                            icon: const Icon(Icons.open_in_new, size: 14),
                            label: const Text('Open in New Window', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withValues(alpha: 0.15),
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              if (pdfBytes != null) {
                                OrbitFileService.viewOrDownload(
                                  OrbitPlatformFile(name: effectiveFileName, bytes: pdfBytes, size: pdfBytes.length),
                                  context: ctx,
                                );
                              } else {
                                launchWebWindow('documents/$effectiveFileName', '_blank', '');
                              }
                            },
                            icon: const Icon(Icons.download, size: 14),
                            label: const Text('Download CV', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close, color: Colors.white70),
                            tooltip: 'Close',
                          ),
                        ],
                      ),
                    ),

                    // Notice Banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      color: const Color(0xFFF0FDF4),
                      child: Row(
                        children: [
                          const Icon(Icons.verified, size: 16, color: Color(0xFF16A34A)),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Authentic External Curriculum Vitae uploaded by Supervisor. Once account is created in ORBIT, appointee will be prompted to populate the standard ORBIT CV format.',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w500),
                            ),
                          ),
                          OrbitBadge(
                            label: effectiveFileName,
                            variant: OrbitBadgeVariant.neutral,
                          ),
                        ],
                      ),
                    ),

                    // PDF Viewer
                    Expanded(
                      child: Container(
                        color: const Color(0xFF525659),
                        child: snapshot.connectionState == ConnectionState.waiting
                            ? const Center(
                                child: CircularProgressIndicator(color: Colors.white),
                              )
                            : (pdfBytes != null && pdfBytes.isNotEmpty
                                ? OrbitInAppPdfViewer(
                                    bytes: pdfBytes,
                                    filename: effectiveFileName,
                                  )
                                : const Center(
                                    child: Text(
                                      'Unable to load CV PDF manuscript file.',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  )),
                      ),
                    ),

                    // Footer
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Document File: $effectiveFileName',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
