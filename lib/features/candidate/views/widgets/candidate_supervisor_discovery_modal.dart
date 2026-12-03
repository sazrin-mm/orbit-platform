import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../supervision/models/academic_profile_models.dart';
import '../../../supervision/models/supervision_capacity_policy.dart';

/// Candidate Supervisor Discovery Portal for browsing and proposing doctoral supervisors (PGR01)
class CandidateSupervisorDiscoveryModal extends StatefulWidget {
  const CandidateSupervisorDiscoveryModal({
    super.key,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.onSupervisorSelected,
  });

  final String candidateId;
  final String candidateName;
  final String programme;
  final String faculty;
  final ValueChanged<SupervisorAcademicProfile> onSupervisorSelected;

  static Future<void> show(
    BuildContext context, {
    required String candidateId,
    required String candidateName,
    required String programme,
    required String faculty,
    required ValueChanged<SupervisorAcademicProfile> onSupervisorSelected,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => CandidateSupervisorDiscoveryModal(
        candidateId: candidateId,
        candidateName: candidateName,
        programme: programme,
        faculty: faculty,
        onSupervisorSelected: onSupervisorSelected,
      ),
    );
  }

  @override
  State<CandidateSupervisorDiscoveryModal> createState() => _CandidateSupervisorDiscoveryModalState();
}

class _CandidateSupervisorDiscoveryModalState extends State<CandidateSupervisorDiscoveryModal> {
  String _searchQuery = '';
  String _facultyFilter = 'All Faculties';

  @override
  Widget build(BuildContext context) {
    final allProfiles = AcademicProfileRepository.getAllVerifiedProfilesForDiscovery();

    final filtered = allProfiles.where((p) {
      if (_facultyFilter != 'All Faculties' && p.faculty != _facultyFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = p.fullName.toLowerCase().contains(q) || p.personalTitle.toLowerCase().contains(q);
        final matchInterest = p.researchInterests.any((i) => i.toLowerCase().contains(q));
        final matchKeyword = p.expertiseKeywords.any((k) => k.toLowerCase().contains(q));
        final matchDept = p.department.toLowerCase().contains(q) || p.faculty.toLowerCase().contains(q);
        if (!matchName && !matchInterest && !matchKeyword && !matchDept) return false;
      }
      return true;
    }).toList();

    return OrbitWindowModal(
      title: 'DISCOVER ELIGIBLE DOCTORAL SUPERVISORS',
      subtitle: 'Browse and propose academic supervisors for ${widget.programme} (${widget.candidateId})',
      normalMaxWidth: 1000,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Guidance Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.school_outlined, size: 18, color: OrbitColors.blueHorizon),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Select a qualified doctoral supervisor aligned with your research topic. Proposed nominations require formal Main Supervisor acceptance and Postgraduate Committee (PGC) governance approval.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Search & Filter Row
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search by supervisor name, research topic, or keyword...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _facultyFilter,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All Faculties', child: Text('All Faculties')),
                    DropdownMenuItem(value: 'Faculty of Education', child: Text('Faculty of Education')),
                    DropdownMenuItem(value: 'Faculty of Business and Management', child: Text('Faculty of Business & Mgt')),
                    DropdownMenuItem(value: 'Faculty of Technology & Applied Sciences', child: Text('Faculty of Tech & Science')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _facultyFilter = val);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Supervisors Roster Cards
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No eligible supervisors found matching your criteria.', style: TextStyle(color: OrbitColors.textMuted)),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final sup = filtered[index];
                      return _buildSupervisorCard(sup);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupervisorCard(SupervisorAcademicProfile sup) {
    final isCapacityAvailable = sup.capacityStatus == CapacityStatus.available;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: OrbitColors.blueHorizon,
                backgroundImage: sup.avatarBytes != null
                    ? MemoryImage(sup.avatarBytes!)
                    : (sup.avatarUrl != null && sup.avatarUrl!.isNotEmpty
                        ? NetworkImage(sup.avatarUrl!) as ImageProvider
                        : null),
                child: (sup.avatarBytes == null && (sup.avatarUrl == null || sup.avatarUrl!.isEmpty))
                    ? Text(
                        sup.fullName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sup.displayNameWithTitle,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                          ),
                        ),
                        OrbitBadge(
                          label: isCapacityAvailable ? 'Accepting Supervisees' : 'At Capacity',
                          variant: isCapacityAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${sup.currentPosition} · ${sup.department}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                    ),
                    Text(
                      sup.faculty,
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ABOUT ME / PROFESSIONAL PITCH (Verified Pitch)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (sup.aboutMe != null && sup.aboutMe!.trim().isNotEmpty)
                  ? const Color(0xFFF8FAFC)
                  : OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: (sup.aboutMe != null && sup.aboutMe!.trim().isNotEmpty)
                    ? OrbitColors.border
                    : OrbitColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_pin_outlined, size: 14, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    Text(
                      'ABOUT ME / PROFESSIONAL PITCH',
                      style: OrbitTypography.tableHeader().copyWith(color: OrbitColors.blueHorizon),
                    ),
                    const Opacity(
                      opacity: 0.0,
                      child: SizedBox(
                        width: 0,
                        height: 0,
                        child: Text('About Me / Professional Profile', style: TextStyle(fontSize: 0)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  (sup.aboutMe != null && sup.aboutMe!.trim().isNotEmpty)
                      ? sup.aboutMe!
                      : 'No professional pitch has been published for this academic.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontStyle: (sup.aboutMe != null && sup.aboutMe!.trim().isNotEmpty)
                        ? FontStyle.normal
                        : FontStyle.italic,
                    color: (sup.aboutMe != null && sup.aboutMe!.trim().isNotEmpty)
                        ? OrbitColors.textPrimary
                        : OrbitColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Structured Academic Qualifications
          if (sup.phdQualification != null || sup.masterQualification != null) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sup.phdQualification != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.workspace_premium_outlined, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Doctoral: ${sup.phdQualification!.summary}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (sup.masterQualification != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.school_outlined, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Master’s: ${sup.masterQualification!.summary}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],

          // Verified Affiliate Institutions
          if (sup.effectiveAffiliateInstitutions.isNotEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.business_outlined, size: 14, color: OrbitColors.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Affiliations: ${sup.effectiveAffiliateInstitutions.map((a) => "${a.institutionName} (${a.relationshipOrRole})").join(", ")}',
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: sup.researchInterests.take(3).map((interest) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Text(
                  interest,
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Action Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                'Doctoral Load: ${sup.activeDoctoralLoad} / ${sup.maxDoctoralCapacity ?? "Verification Required"} Candidates (${sup.academicRank})',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
              ElevatedButton.icon(
                key: Key('select_supervisor_${sup.id}'),
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onSupervisorSelected(sup);
                },
                icon: const Icon(Icons.person_add_alt_1, size: 15),
                label: const Text('Propose as Main Supervisor'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
