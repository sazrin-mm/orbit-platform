import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/models/application_models.dart';
import '../../../supervision/models/academic_profile_models.dart';

/// Modal to view full details of candidate's supervisory committee.
class SupervisorDetailsModal extends StatelessWidget {
  const SupervisorDetailsModal({
    super.key,
    required this.supervisors,
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.candidateId = 'CGS-2023-8819',
  });

  final List<AcademicSupervisor> supervisors;
  final String candidateName;
  final String candidateId;

  static Future<void> show(
    BuildContext context, {
    required List<AcademicSupervisor> supervisors,
    String candidateName = 'Ahmad Razak Bin Ismail',
    String candidateId = 'CGS-2023-8819',
  }) {
    return showDialog(
      context: context,
      builder: (context) => SupervisorDetailsModal(
        supervisors: supervisors,
        candidateName: candidateName,
        candidateId: candidateId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
        title: 'Supervisory Committee Details',
        subtitle: '$candidateName ($candidateId) · Official Appointment',
        titleIcon: Icons.supervisor_account_rounded,
        statusBadge: 'Appointed Committee',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 780,
        normalMaxHeight: 740,
        body: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            children: [
                  ...supervisors.map((s) {
                    final isMain = s.role.contains('Main');
                    final phone = isMain ? '+60 3-7801 2000 (Ext. 2104)' : '+60 3-7801 2000 (Ext. 2118)';
                    final canonicalId = s.canonicalAcademicId ??
                        (s.name.contains('Hamzah')
                            ? 'supervisor_hamzah'
                            : (s.name.contains('Noraini')
                                ? 'co_supervisor_noraini'
                                : (s.name.contains('David Wong') ? 'pd_david_wong' : null)));
                    final verified = canonicalId != null ? AcademicProfileRepository.getVerifiedProfile(canonicalId) : null;
                    final pitch = verified?.aboutMe;

                    return Container(
                      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                      child: OrbitCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isMain
                                      ? OrbitColors.blueHorizon
                                      : OrbitColors.muniraViolet,
                                  child: Text(
                                    s.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: OrbitSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: OrbitTypography.sectionTitle().copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          OrbitBadge(
                                            label: s.role,
                                            variant: isMain
                                                ? OrbitBadgeVariant.primary
                                                : OrbitBadgeVariant.secondary,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              s.institutionName != null
                                                  ? '${s.displayCategory} · ${s.institutionName}'
                                                  : s.displayCategory,
                                              style: OrbitTypography.bodySmall(
                                                color: OrbitColors.textMuted,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: OrbitSpacing.lg),

                            // Details Grid
                            _buildDetailRow(
                              icon: Icons.person_outline_rounded,
                              label: 'Academic Category',
                              value: s.displayCategory,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              icon: Icons.business_outlined,
                              label: 'Employer Institution',
                              value: s.displayInstitutionName,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              icon: Icons.school_outlined,
                              label: 'Qualification',
                              value: s.qualification.isNotEmpty
                                  ? s.qualification
                                  : 'Doctor of Philosophy (Education)',
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              icon: Icons.psychology_outlined,
                              label: 'Areas of Expertise',
                              value: s.expertiseKeywords.isNotEmpty
                                  ? s.expertiseKeywords.join(', ')
                                  : 'Educational Leadership, Digital Pedagogy',
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              icon: Icons.email_outlined,
                              label: 'Email Address',
                              value: s.displayEmail,
                              isLink: s.email != null,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              icon: Icons.phone_outlined,
                              label: 'Office Contact',
                              value: phone,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Icon(Icons.description_outlined, size: 16, color: OrbitColors.textMuted),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 140,
                                  child: Text(
                                    'Supervisory CV',
                                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    s.cvDocumentUrl ?? 'CV_Document.pdf',
                                    style: OrbitTypography.body(
                                      color: OrbitColors.blueHorizon,
                                      fontWeight: FontWeight.w600,
                                    ).copyWith(fontSize: 12.5),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Downloading ${s.cvDocumentUrl ?? "Supervisory CV"}...'),
                                        backgroundColor: OrbitColors.blueHorizon,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.download_rounded, size: 13),
                                  label: const Text('Download CV', style: TextStyle(fontSize: 11)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: const Size(0, 28),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: OrbitSpacing.md),
                            Text('ABOUT ME / PROFESSIONAL PITCH', style: OrbitTypography.tableHeader()),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: (pitch != null && pitch.trim().isNotEmpty)
                                    ? OrbitColors.blueHorizon.withValues(alpha: 0.04)
                                    : OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                                border: Border.all(
                                  color: (pitch != null && pitch.trim().isNotEmpty)
                                      ? OrbitColors.blueHorizon.withValues(alpha: 0.2)
                                      : OrbitColors.border,
                                ),
                              ),
                              child: Text(
                                (pitch != null && pitch.trim().isNotEmpty)
                                    ? pitch
                                    : 'No professional pitch has been published for this academic.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  fontStyle: (pitch != null && pitch.trim().isNotEmpty)
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                  color: (pitch != null && pitch.trim().isNotEmpty)
                                      ? OrbitColors.textPrimary
                                      : OrbitColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
        footer: Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: OrbitColors.border)),
            color: OrbitColors.surfaceSubdued,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                key: const Key('supervisor_details_close_button'),
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLink = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: OrbitColors.textMuted),
        const SizedBox(width: 8),
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: OrbitTypography.body(
              color: isLink ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
              fontWeight: isLink ? FontWeight.w600 : FontWeight.w500,
            ).copyWith(fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}
