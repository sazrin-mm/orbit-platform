import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../data/academic_directory_repository.dart';

/// Interactive Supervisor Academic Discovery Modal for PGR01 & PGR02.
/// Allows candidates to browse, search, and nominate prospective Main and Co-Supervisors.
/// Strictly enforces candidate privacy by not exposing any supervisee rosters.
class SupervisorDiscoveryModal extends StatefulWidget {
  const SupervisorDiscoveryModal({
    super.key,
    required this.onSupervisorSelected,
    this.targetRole = 'Main Supervisor',
    this.preselectedFaculty = 'All Faculties',
  });

  final void Function(AcademicStaffProfile profile, String targetRole) onSupervisorSelected;
  final String targetRole;
  final String preselectedFaculty;

  static Future<void> show(
    BuildContext context, {
    required void Function(AcademicStaffProfile profile, String targetRole) onSupervisorSelected,
    String targetRole = 'Main Supervisor',
    String preselectedFaculty = 'All Faculties',
  }) {
    return showDialog(
      context: context,
      builder: (context) => SupervisorDiscoveryModal(
        onSupervisorSelected: onSupervisorSelected,
        targetRole: targetRole,
        preselectedFaculty: preselectedFaculty,
      ),
    );
  }

  @override
  State<SupervisorDiscoveryModal> createState() => _SupervisorDiscoveryModalState();
}

class _SupervisorDiscoveryModalState extends State<SupervisorDiscoveryModal> {
  final TextEditingController _searchController = TextEditingController();
  late String _selectedFaculty;
  String _selectedRank = 'All Ranks';
  bool _availableOnly = false;
  AcademicStaffProfile? _viewingProfile;

  final List<String> _faculties = [
    'All Faculties',
    'Faculty of Education',
    'Faculty of Business & Management',
    'Faculty of Technology & Applied Sciences',
    'Faculty of Social Sciences & Humanities',
    'Faculty of Health Sciences',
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
      availableOnly: _availableOnly,
    );

    return OrbitWindowModal(
      title: 'Academic Staff Directory — Supervisor Discovery',
      subtitle: 'Browse and nominate accredited supervisors for ${widget.targetRole}',
      titleIcon: Icons.school_rounded,
      versionBadge: 'PGR DIRECTORY',
      statusBadge: '${results.length} Academics Found',
      statusBadgeVariant: OrbitBadgeVariant.primary,
      normalMaxWidth: 1040,
      normalMaxHeight: 840,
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
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search by academic name, expertise, discipline, or qualification...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: OrbitColors.blueHorizon),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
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
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              ),
                              style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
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
                                isDense: true,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              ),
                              style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                              items: _ranks.map((r) {
                                return DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedRank = v ?? 'All Ranks'),
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.sm),
                          FilterChip(
                            label: const Text('Available Only', style: TextStyle(fontSize: 11.5)),
                            selected: _availableOnly,
                            onSelected: (v) => setState(() => _availableOnly = v),
                            selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                            checkmarkColor: OrbitColors.blueHorizon,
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
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: OrbitColors.blueHorizon,
                                          child: Text(
                                            profile.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                          ),
                                        ),
                                        const SizedBox(width: OrbitSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                profile.name,
                                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                              ),
                                              Text(
                                                '${profile.academicTitle} · ${profile.faculty}',
                                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                                              ),
                                              const SizedBox(height: 4),
                                              OrbitBadge(
                                                label: profile.capacityStatusLabel,
                                                variant: profile.isAvailable ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Qualification: ${profile.qualification}',
                                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 4,
                                      runSpacing: 4,
                                      children: profile.expertise.take(3).map((e) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: OrbitColors.surfaceSubdued,
                                            borderRadius: OrbitSpacing.borderRadiusSm,
                                            border: Border.all(color: OrbitColors.border),
                                          ),
                                          child: Text(e, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                                        );
                                      }).toList(),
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
                              child: Text(
                                _viewingProfile!.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _viewingProfile!.name,
                                    style: OrbitTypography.sectionTitle().copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _viewingProfile!.academicTitle,
                                    style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    _viewingProfile!.faculty,
                                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                  ),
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
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  widget.onSupervisorSelected(_viewingProfile!, widget.targetRole);
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                                label: Text('Nominate as Proposed ${widget.targetRole}'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: OrbitColors.blueHorizon,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _showContactAcademicDialog(_viewingProfile!);
                                },
                                icon: const Icon(Icons.chat_outlined, size: 15),
                                label: const Text('Chat / Contact'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.blueHorizon,
                                  side: const BorderSide(color: OrbitColors.blueHorizon),
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Academic Office Line: ${_viewingProfile!.phone} (Available Mon-Fri, 9am-5pm)'),
                                      backgroundColor: OrbitColors.blueHorizon,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.call_outlined, size: 15),
                                label: Text('Call (${_viewingProfile!.phone})'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.textSecondary,
                                  side: const BorderSide(color: OrbitColors.border),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                          ],
                        ),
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
                        Text(_viewingProfile!.qualification, style: const TextStyle(fontSize: 12.5)),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('RESEARCH PROFILE & SUMMARY', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text(_viewingProfile!.researchSummary, style: const TextStyle(fontSize: 12.5, height: 1.45)),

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
                              child: Text(e, style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: OrbitSpacing.md),

                        Text('CONTACT & OFFICE', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text('Email: ${_viewingProfile!.email}', style: const TextStyle(fontSize: 12)),
                        Text('Phone: ${_viewingProfile!.phone}', style: const TextStyle(fontSize: 12)),
                        Text('Office: ${_viewingProfile!.officeLocation}', style: const TextStyle(fontSize: 12)),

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

  void _showContactAcademicDialog(AcademicStaffProfile profile) {
    final msgController = TextEditingController(
      text: 'Dear ${profile.name},\n\nI am a doctoral candidate in ${profile.faculty}. I am writing to introduce myself and inquire if you might have capacity to serve as my ${widget.targetRole} for my proposed doctoral research.\n\nLooking forward to hearing from you.',
    );

    showDialog(
      context: context,
      builder: (ctx) => OrbitWindowModal(
        title: 'Pre-Nomination Academic Contact',
        subtitle: 'Initiate supervision inquiry with ${profile.name}',
        titleIcon: Icons.chat_bubble_outline_rounded,
        normalMaxWidth: 640,
        normalMaxHeight: 520,
        body: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: OrbitColors.blueHorizon,
                    child: Text(
                      profile.name.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text('${profile.email} · ${profile.academicTitle}', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: OrbitSpacing.md),
              const Text('Inquiry Message (Pre-Nomination Consultation):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Expanded(
                child: TextField(
                  controller: msgController,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Enter your message to the academic...',
                  ),
                ),
              ),
            ],
          ),
        ),
        footer: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: OrbitSpacing.md),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pre-nomination inquiry message dispatched to ${profile.name} (${profile.email}).'),
                    backgroundColor: OrbitColors.success,
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 14),
              label: const Text('Send Inquiry Message'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
