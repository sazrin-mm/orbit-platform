import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/academic_profile_models.dart';

/// Professional OUM CV Preview Modal matching institutional academic dossier standards
class OumCvPreviewModal extends StatelessWidget {
  const OumCvPreviewModal({
    super.key,
    required this.profile,
  });

  final SupervisorAcademicProfile profile;

  static Future<void> show(
    BuildContext context, {
    required SupervisorAcademicProfile profile,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => OumCvPreviewModal(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'ACADEMIC CURRICULUM VITAE — OUM DOSSIER FORMAT',
      subtitle: '${profile.displayNameWithTitle} · ${profile.faculty}',
      normalMaxWidth: 900,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Close Preview'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: OrbitColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Letterhead
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: OrbitColors.primaryGradient,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      profile.fullName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OPEN UNIVERSITY MALAYSIA',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: OrbitColors.blueHorizon),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.displayNameWithTitle,
                          style: OrbitTypography.pageTitle().copyWith(fontSize: 22),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${profile.currentPosition} · ${profile.department}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          profile.faculty,
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      OrbitBadge(
                        label: profile.verificationStatus.label,
                        variant: profile.verificationStatus == ProfileVerificationStatus.verified
                            ? OrbitBadgeVariant.success
                            : OrbitBadgeVariant.warning,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Verified Academic CV',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                ],
              ),

              const Divider(height: 32, thickness: 1.5, color: OrbitColors.blueHorizon),

              if (profile.aboutMe != null && profile.aboutMe!.isNotEmpty) ...[
                _buildCvSectionHeader('PROFESSIONAL PROFILE / ABOUT ME'),
                const SizedBox(height: 6),
                Text(
                  profile.aboutMe!,
                  style: const TextStyle(fontSize: 12.5, height: 1.45, color: OrbitColors.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.lg),
              ],

              // Section 1: Academic Identity & Credentials
              _buildCvSectionHeader('1. ACADEMIC CREDENTIALS & QUALIFICATIONS'),
              const SizedBox(height: 8),
              if (profile.phdQualification != null)
                _buildCvQualificationTile(profile.phdQualification!),
              if (profile.masterQualification != null)
                _buildCvQualificationTile(profile.masterQualification!),
              for (final qual in profile.otherQualifications)
                _buildCvQualificationTile(qual),

              const SizedBox(height: OrbitSpacing.lg),

              // Section 2: Supervision Experience & Authoritative Capacity
              _buildCvSectionHeader('2. POSTGRADUATE SUPERVISION TRACK RECORD (3-SOURCE GOVERNANCE)'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildSupervisionStat(
                            'Doctoral (OUM Graduated)',
                            profile.isHistoricalCompletionsVerified
                                ? '${profile.doctoralSupervisionCompleted} PhD Graduated'
                                : '${profile.doctoralSupervisionCompleted} PhD Graduated (Unverified)',
                            profile.isHistoricalCompletionsVerified
                                ? OrbitColors.successText
                                : OrbitColors.warningText,
                          ),
                        ),
                        Expanded(
                          child: _buildSupervisionStat(
                            'Doctoral Active Load',
                            '${profile.doctoralSupervisionOngoing} / ${profile.maxDoctoralCapacity ?? 'Verification Required'}',
                            OrbitColors.blueHorizon,
                          ),
                        ),
                        Expanded(
                          child: _buildSupervisionStat(
                            'Master\'s (OUM Graduated)',
                            '${profile.masterSupervisionCompleted} Graduated',
                            OrbitColors.textSecondary,
                          ),
                        ),
                        Expanded(
                          child: _buildSupervisionStat(
                            'Capacity Status',
                            profile.capacityStatus.label,
                            OrbitColors.successText,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '• OUM Record: ${profile.oumSupervisionRecord.doctoralOngoing} Active Doctoral, ${profile.oumSupervisionRecord.doctoralCompleted} Graduated PhD, ${profile.oumSupervisionRecord.masterCompleted} Graduated Master\'s',
                            style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(fontSize: 11),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '• External Record: ${profile.externalSupervisionExperience.doctoralCompleted} Graduated PhD, ${profile.externalSupervisionExperience.masterCompleted} Graduated Master\'s (${profile.externalSupervisionExperience.verificationStatus.label})',
                            style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.lg),

              // Section 3: Research Expertise & Interests
              _buildCvSectionHeader('3. RESEARCH SPECIALISATIONS & KEYWORDS'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: profile.researchInterests.map((interest) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      interest,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: OrbitSpacing.lg),

              // Section 4: Verified Publications
              _buildCvSectionHeader('4. VERIFIED ACADEMIC PUBLICATIONS (${profile.publications.length})'),
              const SizedBox(height: 8),
              for (int i = 0; i < profile.publications.length; i++) ...[
                _buildCvPublicationTile(i + 1, profile.publications[i]),
                if (i < profile.publications.length - 1) const Divider(height: 16),
              ],

              const SizedBox(height: OrbitSpacing.lg),

              // Section 5: Institutional Affiliations & Declarations
              _buildCvSectionHeader('5. INSTITUTIONAL AFFILIATIONS & ETHICS DECLARATION'),
              const SizedBox(height: 8),
              if (profile.effectiveAffiliateInstitutions.isEmpty)
                const Text(
                  'Primary Affiliation: Open University Malaysia (No external affiliate institutions recorded)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                )
              else ...[
                const Text(
                  'Primary Affiliation: Open University Malaysia',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Affiliate Institutions: ${profile.effectiveAffiliateInstitutions.map((a) => "${a.institutionName} (${a.relationshipOrRole}${a.periodOrYear != null ? ', ${a.periodOrYear}' : ''})").join(" · ")}',
                  style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                'Conflict of Interest Declaration: ${profile.conflictDeclarationText}',
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),

              const SizedBox(height: OrbitSpacing.xl),

              // Footer Verification Notice
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, size: 16, color: OrbitColors.successText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This Academic CV is an authoritative institutional record maintained within ORBIT Postgraduate Governance. Last verified: 2026.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCvSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: OrbitColors.blueHorizon,
      ),
    );
  }

  Widget _buildCvQualificationTile(AcademicQualification qual) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.school, size: 16, color: OrbitColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary),
                children: [
                  TextSpan(text: '${qual.degreeTitle} (${qual.fieldOfStudy})', style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: ' — ${qual.awardingInstitution}, ${qual.country} (${qual.graduationYear})', style: const TextStyle(color: OrbitColors.textSecondary)),
                ],
              ),
            ),
          ),
          if (qual.isVerified)
            const OrbitBadge(label: 'Verified', variant: OrbitBadgeVariant.success),
        ],
      ),
    );
  }

  Widget _buildSupervisionStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }

  Widget _buildCvPublicationTile(int index, AcademicPublication pub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$index. ', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            Expanded(
              child: Text(
                '“${pub.title}”',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${pub.authors} (${pub.publicationYear}). ${pub.journalOrConference}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                ),
              ),
              if (pub.indexingSource != PublicationIndexingSource.none) ...[
                const SizedBox(width: 8),
                OrbitBadge(
                  label: pub.indexingSource.label,
                  variant: OrbitBadgeVariant.primary,
                ),
              ],
              if (pub.quartile != PublicationQuartile.notApplicable) ...[
                const SizedBox(width: 4),
                OrbitBadge(
                  label: pub.quartile.label,
                  variant: pub.quartile == PublicationQuartile.q1 || pub.quartile == PublicationQuartile.q2
                      ? OrbitBadgeVariant.success
                      : OrbitBadgeVariant.neutral,
                ),
              ],
            ],
          ),
        ),
        if (pub.doiOrUrl != null)
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 2),
            child: Text(
              pub.doiOrUrl!,
              style: const TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
            ),
          ),
      ],
    );
  }
}
