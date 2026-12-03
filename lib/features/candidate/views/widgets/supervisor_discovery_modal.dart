import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_chat_composer.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../data/academic_directory_repository.dart';
import '../../data/pre_nomination_inquiry_repository.dart';

/// Interactive Supervisor Academic Discovery Modal for PGR01 & PGR02.
/// Allows candidates to browse, search, and nominate prospective Main and Co-Supervisors.
/// Strictly enforces candidate privacy by not exposing any supervisee rosters.
class SupervisorDiscoveryModal extends StatefulWidget {
  const SupervisorDiscoveryModal({
    super.key,
    required this.onSupervisorSelected,
    this.targetRole = 'Main Supervisor',
    this.preselectedFaculty = 'All Faculties',
    this.initialAffiliation = 'All',
    this.customTitle,
    this.customSubtitle,
    this.customActionLabel,
  });

  final void Function(AcademicStaffProfile profile, String targetRole) onSupervisorSelected;
  final String targetRole;
  final String preselectedFaculty;
  final String initialAffiliation;
  final String? customTitle;
  final String? customSubtitle;
  final String? customActionLabel;

  static Future<void> show(
    BuildContext context, {
    required void Function(AcademicStaffProfile profile, String targetRole) onSupervisorSelected,
    String targetRole = 'Main Supervisor',
    String preselectedFaculty = 'All Faculties',
    String initialAffiliation = 'All',
    String? customTitle,
    String? customSubtitle,
    String? customActionLabel,
  }) {
    return showDialog(
      context: context,
      builder: (context) => SupervisorDiscoveryModal(
        onSupervisorSelected: onSupervisorSelected,
        targetRole: targetRole,
        preselectedFaculty: preselectedFaculty,
        initialAffiliation: initialAffiliation,
        customTitle: customTitle,
        customSubtitle: customSubtitle,
        customActionLabel: customActionLabel,
      ),
    );
  }

  @override
  State<SupervisorDiscoveryModal> createState() => _SupervisorDiscoveryModalState();
}

class _SupervisorDiscoveryModalState extends State<SupervisorDiscoveryModal> {
  final TextEditingController _searchController = TextEditingController();
  late String _selectedFaculty;
  late String _selectedAffiliation;
  String _selectedRank = 'All Ranks';
  bool _availableOnly = false;
  AcademicStaffProfile? _viewingProfile;

  final List<String> _faculties = [
    'All Faculties',
    'Faculty of Education',
    'Faculty of Business & Management',
    'Faculty of Technology & Applied Sciences',
    'Faculty of Social Sciences & Humanities',
    'Faculty of Computing & Analytics',
  ];

  final List<String> _ranks = [
    'All Ranks',
    'Professor',
    'Associate Professor',
    'Senior Lecturer',
  ];

  @override
  void initState() {
    super.initState();
    _selectedFaculty = widget.preselectedFaculty;
    _selectedAffiliation = widget.initialAffiliation;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = AcademicDirectoryRepository.search(
      query: _searchController.text,
      faculty: _selectedFaculty,
      rank: _selectedRank,
      affiliationType: _selectedAffiliation,
      availableOnly: _availableOnly,
    );

    return OrbitWindowModal(
      keyPrefix: 'supervisor_discovery',
      onClose: () => Navigator.of(context).pop(),
      title: widget.customTitle ?? 'Academic Staff Directory — Supervisor Discovery',
      subtitle: widget.customSubtitle ?? 'Browse and nominate accredited supervisors for ${widget.targetRole}',
      titleIcon: Icons.school_rounded,
      versionBadge: 'PGR DIRECTORY',
      statusBadge: '${results.length} Academics Found',
      statusBadgeVariant: OrbitBadgeVariant.primary,
      normalMaxWidth: 1200,
      normalMaxHeight: 880,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Pane: Search, Filters & Staff List
          Expanded(
            flex: _viewingProfile != null ? 3 : 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter and Search Header
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: const BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    border: Border(bottom: BorderSide(color: OrbitColors.border)),
                  ),
                  child: Column(
                    children: [
                      // Search field
                      TextField(
                        controller: _searchController,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search by academic name, expertise, discipline, or qualification...',
                          hintStyle: const TextStyle(fontSize: 15, color: OrbitColors.textMuted),
                          prefixIcon: const Icon(Icons.search_rounded, size: 22, color: OrbitColors.blueHorizon),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 20),
                                  onPressed: () => setState(() => _searchController.clear()),
                                )
                              : null,
                          isDense: true,
                          border: const OutlineInputBorder(),
                          fillColor: OrbitColors.surface,
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.sm),

                      // Filter Row
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedFaculty,
                              isDense: true,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Faculty',
                                labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              style: const TextStyle(fontSize: 15, color: OrbitColors.textPrimary, fontWeight: FontWeight.w600),
                              items: _faculties.map((f) {
                                return DropdownMenuItem(value: f, child: Text(f, overflow: TextOverflow.ellipsis));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedFaculty = v ?? 'All Faculties'),
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.sm),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedRank,
                              isDense: true,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Academic Rank',
                                labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              style: const TextStyle(fontSize: 15, color: OrbitColors.textPrimary, fontWeight: FontWeight.w600),
                              items: _ranks.map((r) {
                                return DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedRank = v ?? 'All Ranks'),
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.sm),
                          FilterChip(
                            label: const Text('Available Only', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                            selected: _availableOnly,
                            onSelected: (v) => setState(() => _availableOnly = v),
                            selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                            checkmarkColor: OrbitColors.blueHorizon,
                          ),
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.sm),

                      // Affiliation Filter Chips (Internal vs External)
                      Row(
                        children: [
                          const Text('Affiliation: ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: OrbitColors.textSecondary)),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('All Academics', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                            selected: _selectedAffiliation == 'All',
                            onSelected: (sel) {
                              if (sel) setState(() => _selectedAffiliation = 'All');
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Internal Academics (OUM)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                            selected: _selectedAffiliation == 'Internal',
                            selectedColor: const Color(0xFFDCFCE7),
                            checkmarkColor: const Color(0xFF16A34A),
                            onSelected: (sel) {
                              if (sel) setState(() => _selectedAffiliation = 'Internal');
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('External Academics', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                            selected: _selectedAffiliation == 'External',
                            selectedColor: const Color(0xFFFEF3C7),
                            checkmarkColor: const Color(0xFFD97706),
                            onSelected: (sel) {
                              if (sel) setState(() => _selectedAffiliation = 'External');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Staff List View
                Expanded(
                  child: results.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.person_search_rounded, size: 48, color: OrbitColors.textMuted),
                              const SizedBox(height: OrbitSpacing.md),
                              Text('No academic profiles matching current filters.', style: OrbitTypography.sectionTitle()),
                              const SizedBox(height: 4),
                              Text('Try broadening your search keywords or resetting filters.', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
                          itemBuilder: (context, index) {
                            final profile = results[index];
                            final isSelected = _viewingProfile?.id == profile.id;

                            return InkWell(
                              onTap: () => setState(() => _viewingProfile = profile),
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              child: Container(
                                padding: const EdgeInsets.all(OrbitSpacing.md),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? OrbitColors.blueHorizon.withValues(alpha: 0.06)
                                      : OrbitColors.surface,
                                  borderRadius: OrbitSpacing.borderRadiusMd,
                                  border: Border.all(
                                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [                                       CircleAvatar(
                                         radius: 24,
                                         backgroundColor: OrbitColors.blueHorizon,
                                         backgroundImage: profile.avatarBytes != null
                                             ? MemoryImage(profile.avatarBytes!)
                                             : (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty
                                                 ? NetworkImage(profile.avatarUrl!) as ImageProvider
                                                 : null),
                                         child: (profile.avatarBytes == null && (profile.avatarUrl == null || profile.avatarUrl!.isEmpty))
                                             ? Text(
                                                 profile.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                                                 style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                                               )
                                             : null,
                                       ),
                                       const SizedBox(width: OrbitSpacing.sm),
                                       Expanded(
                                         child: Column(
                                           crossAxisAlignment: CrossAxisAlignment.start,
                                           children: [
                                             Text(
                                               profile.name,
                                               style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF0F172A)),
                                             ),
                                             const SizedBox(height: 2),
                                             Text(
                                               '${profile.academicTitle} · ${profile.faculty}',
                                               style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: OrbitColors.textMuted),
                                             ),
                                             const SizedBox(height: 5),
                                             OrbitBadge(
                                               label: profile.capacityStatusLabel,
                                               variant: profile.isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                             ),
                                           ],
                                         ),
                                       ),
                                     ],
                                   ),
                                   const SizedBox(height: 10),
                                   Text(
                                     'Qualification: ${profile.qualification}',
                                     style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                                   ),
                                   if (profile.professionalPitch != null && profile.professionalPitch!.trim().isNotEmpty) ...[
                                     const SizedBox(height: 8),
                                     Row(
                                       crossAxisAlignment: CrossAxisAlignment.start,
                                       children: [
                                         const Icon(Icons.format_quote_rounded, size: 16, color: OrbitColors.blueHorizon),
                                         const SizedBox(width: 4),
                                         Expanded(
                                           child: Text(
                                             profile.professionalPitch!,
                                             maxLines: 2,
                                             overflow: TextOverflow.ellipsis,
                                             style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: OrbitColors.textSecondary),
                                           ),
                                         ),
                                       ],
                                     ),
                                   ],
                                   const SizedBox(height: 8),
                                   Wrap(
                                     spacing: 6,
                                     runSpacing: 6,
                                     children: profile.expertise.take(3).map((e) {
                                       return Container(
                                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                         decoration: BoxDecoration(
                                           color: OrbitColors.surfaceSubdued,
                                           borderRadius: OrbitSpacing.borderRadiusSm,
                                           border: Border.all(color: OrbitColors.border),
                                         ),
                                         child: Text(e, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary)),
                                       );
                                     }).toList(),
                                   ),
                                   const SizedBox(height: 10),
                                   Row(
                                     mainAxisAlignment: MainAxisAlignment.end,
                                     children: [
                                       OutlinedButton.icon(
                                         icon: const Icon(Icons.description_rounded, size: 15),
                                         label: const Text('Lihat CV / View CV'),
                                         style: OutlinedButton.styleFrom(
                                           foregroundColor: OrbitColors.blueHorizon,
                                           side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.2),
                                           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                           textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                                         ),
                                         onPressed: () => _showAcademicCvModal(profile),
                                       ),
                                     ],
                                   ),
                                 ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          // Right Pane: Full Detail & Selection Action (if profile selected)
          if (_viewingProfile != null) ...[
            const VerticalDivider(width: 1, color: OrbitColors.border),
            Expanded(
              flex: 4,
              child: Container(
                color: OrbitColors.surfaceSubdued.withValues(alpha: 0.3),
                child: SelectionArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: OrbitColors.blueHorizon,
                              backgroundImage: _viewingProfile!.avatarBytes != null
                                  ? MemoryImage(_viewingProfile!.avatarBytes!)
                                  : (_viewingProfile!.avatarUrl != null && _viewingProfile!.avatarUrl!.isNotEmpty
                                      ? NetworkImage(_viewingProfile!.avatarUrl!) as ImageProvider
                                      : null),
                              child: (_viewingProfile!.avatarBytes == null &&
                                      (_viewingProfile!.avatarUrl == null || _viewingProfile!.avatarUrl!.isEmpty))
                                  ? Text(
                                      _viewingProfile!.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_viewingProfile!.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                                  const SizedBox(height: 2),
                                  Text(_viewingProfile!.academicTitle, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
                                  Text(_viewingProfile!.faculty, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: OrbitColors.textMuted)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => setState(() => _viewingProfile = null),
                            ),
                          ],
                        ),

                        const SizedBox(height: OrbitSpacing.md),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [

                            ElevatedButton.icon(
                              onPressed: () {
                                widget.onSupervisorSelected(_viewingProfile!, widget.targetRole);
                                Navigator.of(context).pop();
                              },
                              icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                              label: Text('Nominate as Proposed ${widget.targetRole}'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                _showContactAcademicDialog(_viewingProfile!);
                              },
                              icon: const Icon(Icons.chat_outlined, size: 15),
                              label: const Text('Chat / Contact'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: OrbitColors.blueHorizon,
                                side: const BorderSide(color: OrbitColors.blueHorizon),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _showAcademicCvModal(_viewingProfile!),
                              icon: const Icon(Icons.description_rounded, size: 16),
                              label: const Text('Lihat CV / View CV'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0369A1),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(height: OrbitSpacing.lg),

                        Text('SUPERVISORY CAPACITY & STATUS', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            OrbitBadge(
                              label: _viewingProfile!.capacityStatusLabel,
                              variant: _viewingProfile!.isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                            ),
                            Text(
                              'Rank Limit: ${_viewingProfile!.capacityLimit} Supervisees',
                              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                            ),
                          ],
                        ),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('QUALIFICATIONS', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text(_viewingProfile!.qualification, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),

                        if (_viewingProfile!.affiliateInstitutions.isNotEmpty) ...[
                          const SizedBox(height: OrbitSpacing.md),
                          Text('AFFILIATE INSTITUTIONS', style: OrbitTypography.tableHeader()),
                          const SizedBox(height: 4),
                          ..._viewingProfile!.affiliateInstitutions.map((inst) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text('• $inst', style: const TextStyle(fontSize: 12.5)),
                            );
                          }),
                        ],

                        const SizedBox(height: OrbitSpacing.md),

                        Text('ABOUT ME / PROFESSIONAL PITCH', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (_viewingProfile!.professionalPitch != null && _viewingProfile!.professionalPitch!.trim().isNotEmpty)
                                ? OrbitColors.blueHorizon.withValues(alpha: 0.04)
                                : OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(
                              color: (_viewingProfile!.professionalPitch != null && _viewingProfile!.professionalPitch!.trim().isNotEmpty)
                                  ? OrbitColors.blueHorizon.withValues(alpha: 0.2)
                                  : OrbitColors.border,
                            ),
                          ),
                          child: Text(
                            (_viewingProfile!.professionalPitch != null && _viewingProfile!.professionalPitch!.trim().isNotEmpty)
                                ? _viewingProfile!.professionalPitch!
                                : 'No professional pitch has been published for this academic.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              fontStyle: (_viewingProfile!.professionalPitch != null && _viewingProfile!.professionalPitch!.trim().isNotEmpty)
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                              color: (_viewingProfile!.professionalPitch != null && _viewingProfile!.professionalPitch!.trim().isNotEmpty)
                                  ? OrbitColors.textPrimary
                                  : OrbitColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            OrbitBadge(
                              label: 'Supervisor Selection Eligible',
                              variant: _viewingProfile!.isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                            ),
                            const OrbitBadge(
                              label: 'Assessor Nomination Eligible',
                              variant: OrbitBadgeVariant.secondary,
                            ),
                            const OrbitBadge(
                              label: 'Examiner Nomination Eligible',
                              variant: OrbitBadgeVariant.primary,
                            ),
                          ],
                        ),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('RESEARCH PROFILE & SUMMARY', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text(_viewingProfile!.researchSummary, style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF334155))),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('AREAS OF EXPERTISE', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _viewingProfile!.expertise.map((e) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
                              ),
                              child: Text(e, style: const TextStyle(fontSize: 15, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w700)),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('CONTACT & OFFICE', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text('Email: ${_viewingProfile!.email}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500)),
                        Text('Office: ${_viewingProfile!.officeLocation}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500)),

                        if (_viewingProfile!.recentPublications.isNotEmpty) ...[
                          const SizedBox(height: OrbitSpacing.md),
                          Text('SELECTED RECENT PUBLICATIONS', style: OrbitTypography.tableHeader()),
                          const SizedBox(height: 4),
                          ..._viewingProfile!.recentPublications.map((pub) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text('• $pub', style: const TextStyle(fontSize: 11.5, height: 1.35, color: OrbitColors.textSecondary)),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      footer: Container(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Candidate view strictly excludes other supervisee names to protect academic privacy.',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.surfaceSubdued,
                foregroundColor: OrbitColors.textPrimary,
              ),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAcademicCvModal(AcademicStaffProfile profile) {
    showDialog(
      context: context,
      builder: (dialogCtx) => OrbitWindowModal(
        keyPrefix: 'cv_modal_${profile.id}',
        title: 'DOKUMEN RASMI: KURIKULUM VITAE (CV V01)',
        subtitle: '${profile.name} • ${profile.institutionName}',
        titleIcon: Icons.picture_as_pdf_rounded,
        statusBadge: 'AUTHENTICATED EVIDENCE',
        statusBadgeVariant: OrbitBadgeVariant.success,
        normalMaxWidth: 860,
        normalMaxHeight: 780,
        enableSelectionArea: true,
        onClose: () => Navigator.pop(dialogCtx),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: OrbitColors.blueHorizon,
                      backgroundImage: profile.avatarBytes != null
                          ? MemoryImage(profile.avatarBytes!)
                          : (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty
                              ? NetworkImage(profile.avatarUrl!) as ImageProvider
                              : null),
                      child: (profile.avatarBytes == null && (profile.avatarUrl == null || profile.avatarUrl!.isEmpty))
                          ? Text(
                              profile.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22),
                            )
                          : null,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${profile.academicTitle} • ${profile.institutionName}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: OrbitColors.blueHorizon),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.faculty,
                            style: const TextStyle(fontSize: 15, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 14),
                const Text(
                  'KELAYAKAN AKADEMIK & TERTINGGI (QUALIFICATIONS)',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Text(
                    profile.qualification,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'BIDANG KEPAKARAN (AREAS OF EXPERTISE)',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: profile.expertise.map((exp) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(exp, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                  )).toList(),
                ),
                if (profile.researchSummary.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'RINGKASAN PENYELIDIKAN & LATAR BELAKANG (RESEARCH PROFILE)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    profile.researchSummary,
                    style: const TextStyle(fontSize: 15.5, height: 1.5, color: Color(0xFF334155)),
                  ),
                ],
                if (profile.recentPublications.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'PENERBITAN TERKINI (SELECTED RECENT PUBLICATIONS)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.5, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 8),
                  ...profile.recentPublications.map((pub) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Expanded(child: Text(pub, style: const TextStyle(fontSize: 15, height: 1.4, color: Color(0xFF334155)))),
                      ],
                    ),
                  )),
                ],
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_rounded, size: 18, color: Color(0xFF16A34A)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rekod CV ini disahkan secara digital oleh Urus Setia ORBIT & Mesyuarat Jawatankuasa Pengajian Siswazah.',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showContactAcademicDialog(AcademicStaffProfile profile) {
    PreNominationContactDialog.show(
      context,
      profile: profile,
      targetRole: widget.targetRole,
    );
  }
}

class PreNominationContactDialog extends StatefulWidget {
  const PreNominationContactDialog({
    super.key,
    required this.profile,
    required this.targetRole,
  });

  final AcademicStaffProfile profile;
  final String targetRole;

  static Future<void> show(
    BuildContext context, {
    required AcademicStaffProfile profile,
    String targetRole = 'Main Supervisor',
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => PreNominationContactDialog(
        profile: profile,
        targetRole: targetRole,
      ),
    );
  }

  @override
  State<PreNominationContactDialog> createState() => _PreNominationContactDialogState();
}

class _PreNominationContactDialogState extends State<PreNominationContactDialog> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final threadKey = PreNominationInquiryRepository.getThreadKey(_currentCandidateId, _academicId);
    PreNominationInquiryRepository.markThreadAsRead(
      threadKey: threadKey,
      readerId: _currentCandidateId,
    );
  }

  String get _currentCandidateId {
    final active = InstitutionConfig.activeProfile;
    if (active.isCandidate) {
      return active.candidateId ?? active.id;
    }
    return 'CGS-2023-8819'; // Default canonical candidate Ahmad Razak
  }

  String get _currentCandidateName {
    final active = InstitutionConfig.activeProfile;
    if (active.isCandidate) return active.displayName;
    return 'Ahmad Razak Bin Ismail';
  }

  String get _academicId => PreNominationInquiryRepository.canonicalizeAcademicId(
        widget.profile.canonicalAcademicId ?? widget.profile.id,
      );

  List<PreNominationMessage> _getMessages() {
    return PreNominationInquiryRepository.getMessages(
      candidateId: _currentCandidateId,
      academicId: _academicId,
      viewerId: _currentCandidateId,
      isStaffOrAdmin: InstitutionConfig.activeProfile.isManager,
    );
  }

  void _handleSendMessage(String text, OrbitPlatformFile? attachment) {
    final now = DateTime.now();
    final threadKey = PreNominationInquiryRepository.getThreadKey(_currentCandidateId, _academicId);

    final msg = PreNominationMessage(
      id: 'pnm-${now.millisecondsSinceEpoch}',
      threadKey: threadKey,
      senderId: _currentCandidateId,
      senderName: _currentCandidateName,
      senderRole: 'Candidate',
      receiverId: _academicId,
      receiverName: widget.profile.name,
      text: text,
      timestamp: now,
      attachment: attachment,
      isPrototypeInMemory: true,
    );

    PreNominationInquiryRepository.sendMessage(msg);
    setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Inquiry message dispatched to ${widget.profile.name}.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = _getMessages();

    return OrbitWindowModal(
      title: 'Pre-Nomination Academic Contact',
      subtitle: 'Initiate supervision consultation with ${widget.profile.name} (${widget.targetRole})',
      titleIcon: Icons.chat_bubble_outline_rounded,
      normalMaxWidth: 760,
      normalMaxHeight: 680,
      body: SelectionArea(
        child: Column(
          children: [
            // Header: Academic Context & Candidate Banner
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: OrbitColors.blueHorizon,
                    backgroundImage: widget.profile.avatarBytes != null
                        ? MemoryImage(widget.profile.avatarBytes!)
                        : (widget.profile.avatarUrl != null && widget.profile.avatarUrl!.isNotEmpty
                            ? NetworkImage(widget.profile.avatarUrl!) as ImageProvider
                            : null),
                    child: (widget.profile.avatarBytes == null &&
                            (widget.profile.avatarUrl == null || widget.profile.avatarUrl!.isEmpty))
                        ? Text(
                            widget.profile.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.profile.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text(
                          '${widget.profile.academicTitle} · ${widget.profile.faculty}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                        Text(
                          'Canonical Academic ID: $_academicId · Candidate: $_currentCandidateName ($_currentCandidateId)',
                          style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  OrbitBadge(
                    label: widget.profile.capacityStatusLabel,
                    variant: widget.profile.isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                  ),
                ],
              ),
            ),

            // Message Thread Area
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.xl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.mark_chat_unread_outlined, size: 36, color: OrbitColors.textMuted),
                            const SizedBox(height: 10),
                            const Text(
                              'No Previous Messages Exchanged',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: OrbitColors.textPrimary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Introduce your proposed research topic, methodology, and attach a research summary, synopsis, or concept note for ${widget.profile.name}\'s review.',
                              textAlign: TextAlign.center,
                              style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg.senderId == _currentCandidateId;

                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            constraints: const BoxConstraints(maxWidth: 580),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? OrbitColors.blueHorizon.withValues(alpha: 0.08)
                                  : OrbitColors.surfaceSubdued,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isMe
                                    ? OrbitColors.blueHorizon.withValues(alpha: 0.3)
                                    : OrbitColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      msg.senderName,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isMe ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  msg.text,
                                  style: const TextStyle(fontSize: 12.5, height: 1.4, color: OrbitColors.textPrimary),
                                ),
                                if (msg.hasAttachment) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: OrbitColors.surface,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: OrbitColors.border),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          msg.attachment!.isPdf
                                              ? Icons.picture_as_pdf
                                              : Icons.description_outlined,
                                          color: msg.attachment!.isPdf ? OrbitColors.error : OrbitColors.blueHorizon,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Research Summary / Synopsis: ${msg.attachment!.name}',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${msg.attachment!.cleanExtension.toUpperCase()} · ${msg.attachment!.formattedSize}',
                                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            OrbitFilePreviewModal.show(context, file: msg.attachment!);
                                          },
                                          icon: const Icon(Icons.visibility_outlined, size: 12),
                                          label: const Text('View / Download', style: TextStyle(fontSize: 11)),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            minimumSize: const Size(0, 28),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Composer Area
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: OrbitColors.border)),
              ),
              child: OrbitChatComposer(
                hintText: 'Enter inquiry message to ${widget.profile.name}...',
                sendButtonLabel: 'Send Inquiry Message',
                storageNote: 'Attach Research Summary / Synopsis · PDF, DOC, DOCX, PPT, PPTX (Max 15 MB) · Prototype in-memory',
                onSend: _handleSendMessage,
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Pre-nomination contact is confidential and does not automatically appoint a supervisor.',
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
