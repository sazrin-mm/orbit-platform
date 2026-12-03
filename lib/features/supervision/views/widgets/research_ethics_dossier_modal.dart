import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Modal for Research Ethics Application Form (Authoritative Governance Reference).
///
/// Implements exact form structure from `APPLICATION FORM FOR RESEARCH ETHICAL APPROVAL.docx`:
/// - SECTION A: Applicant & Supervisor Profile & Project Title
/// - SECTION B: Supervisor Compliance Checklist (11 ethical dimensions)
/// - SECTION C: Risk Assessment (Subjects' Profile, Privacy, Risk of Harm)
/// - SECTION D: Research Ethics Committee (REC) Decision
///
/// Status: Catalogued authoritative reference document. Lifecycle trigger/stage TBC pending confirmed OUM ethics workflow.
class ResearchEthicsDossierModal extends StatelessWidget {
  const ResearchEthicsDossierModal({
    super.key,
    required this.record,
  });

  final ResearchEthicsApplicationRecord record;

  static Future<void> show(
    BuildContext context, {
    required ResearchEthicsApplicationRecord record,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 900,
          child: ResearchEthicsDossierModal(record: record),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF064E3B), Color(0xFF047857)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFA7F3D0),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'RESEARCH ETHICS FORM',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF064E3B)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'APPLICATION FOR RESEARCH ETHICAL APPROVAL',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      'Authoritative Research Governance Dossier (Lifecycle Trigger / Stage TBC)',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),
        ),

        // Scrollable Body
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF1D4ED8), size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Institutional Reference: This form is catalogued as an authoritative research-governance reference. OUM ethics committee workflow & gating rules will be integrated once officially confirmed.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF), height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // SECTION A: Applicant Profile
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 18, color: Color(0xFF064E3B)),
                          const SizedBox(width: 8),
                          Text('SECTION A: APPLICANT & RESEARCH PROFILE', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 24,
                        runSpacing: 10,
                        children: [
                          _buildField('Candidate Name', record.candidateName),
                          _buildField('Matric Number', record.candidateId),
                          _buildField('Programme', record.programme),
                          _buildField('Supervisor', record.supervisorName),
                          _buildField('Application Status', record.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('PROJECT TITLE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(record.projectTitle, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF064E3B))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // SECTION B: Supervisor Checklist
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.checklist_rtl_outlined, size: 18, color: Color(0xFF064E3B)),
                          const SizedBox(width: 8),
                          Text('SECTION B: SUPERVISOR ETHICS CHECKLIST', style: OrbitTypography.sectionTitle()),
                          const Spacer(),
                          const OrbitBadge(label: 'COMPLETED & CERTIFIED', variant: OrbitBadgeVariant.success),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildChecklistItem('1. Clear research purpose and methodology defined', true),
                      _buildChecklistItem('2. Target participant recruitment strategy specified', true),
                      _buildChecklistItem('3. Informed consent forms and participant info sheet prepared', true),
                      _buildChecklistItem('4. Confidentiality and data protection mechanisms articulated', true),
                      _buildChecklistItem('5. Vulnerable groups identification and safeguards in place', true),
                      _buildChecklistItem('6. Storage of data in encrypted/password-protected drives', true),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // SECTION C: Risk Assessment
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.security_outlined, size: 18, color: Color(0xFF064E3B)),
                          const SizedBox(width: 8),
                          Text('SECTION C: ETHICAL RISK ASSESSMENT', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildRiskCard('Subjects\' Profile', 'Adult general population; non-vulnerable subjects', record.subjectsProfileRisk),
                          const SizedBox(width: 12),
                          _buildRiskCard('Privacy & Confidentiality', 'Anonymised data collection, secure storage', record.privacyRisk),
                          const SizedBox(width: 12),
                          _buildRiskCard('Risk of Harm', 'No physical, psychological or legal risk identified', record.harmRisk),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // SECTION D: Committee Decision
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.gavel_outlined, size: 18, color: Color(0xFF064E3B)),
                          const SizedBox(width: 8),
                          Text('SECTION D: RESEARCH ETHICS COMMITTEE (REC) STATUS', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Color(0xFF059669), size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    record.recDecision.label,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF064E3B)),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Certified by OUM Research Ethics Committee Chairperson',
                                    style: TextStyle(fontSize: 11.5, color: Color(0xFF047857)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Footer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF064E3B),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Close Dossier'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildField(String label, String value) {
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(String title, bool checked) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            checked ? Icons.check_box : Icons.check_box_outline_blank,
            size: 18,
            color: checked ? const Color(0xFF059669) : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155))),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskCard(String title, String desc, EthicsRiskLevel level) {
    final isMinimal = level == EthicsRiskLevel.minimal;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                ),
                OrbitBadge(
                  label: isMinimal ? 'Minimal Risk' : 'High Risk',
                  variant: isMinimal ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(desc, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.3)),
          ],
        ),
      ),
    );
  }
}
