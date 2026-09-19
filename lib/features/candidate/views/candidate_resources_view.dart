import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../models/candidate_models.dart';

/// Candidate Resources & Knowledge Centre for ORBIT V1.
///
/// Houses:
/// 1. Knowledge Centre: SOPs, process guides, guidelines, templates, FAQs across 12 categories with internal search.
/// 2. Candidate Announcement Board: Institutional & faculty notices with read tracking.
class CandidateResourcesView extends StatefulWidget {
  const CandidateResourcesView({
    super.key,
    this.initialTab = 0,
    this.onNavigateToRoute,
  });

  final int initialTab;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CandidateResourcesView> createState() => _CandidateResourcesViewState();
}

class _CandidateResourcesViewState extends State<CandidateResourcesView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _selectedKnowledgeCategory = 'All Categories';
  String? _expandedArticleId;
  String? _expandedAnnouncementId;

  final List<String> _knowledgeCategories = [
    'All Categories',
    'Getting Started / Research Journey',
    'Supervisor Nomination & Change',
    'Proposal Development',
    'Proposal Defence',
    'Thesis / Dissertation',
    'Viva Voce',
    'Corrections',
    'Research Title Change',
    'Forms',
    'SOP / Guidelines',
    'Proposal / Thesis Formatting Guide',
    'Frequently Asked Questions',
  ];

  final List<KnowledgeArticle> _articles = const [
    KnowledgeArticle(
      id: 'ka-1',
      title: 'OUM Doctoral Proposal Defence (PGR12-1) Complete Candidate SOP',
      category: 'Proposal Defence',
      summary:
          'Step-by-step guidance on preparing, formatting, and submitting your research proposal manuscript for oral defence.',
      content:
          '1. Prerequisite: Supervisory committee appointed and active registration.\n'
          '2. Required Manuscript: Complete Chapters 1-3 (Introduction, Literature Review, Methodology) with references in APA 7th edition.\n'
          '3. Formatting Checklist: Ensure margins, font size (Arial/Times New Roman), and title length (<=16 words) are verified.\n'
          '4. Submission: Submit via PGR12-1 on ORBIT. Your Main Supervisor will verify readiness and propose assessors.\n'
          '5. Critical Rule: Turnitin Similarity Report is NOT required for Proposal Defence.\n'
          '6. Session Logistics: OUMGC will schedule the official session with a Google Meet link once PGC/MJPAU approve the dossier.',
      downloadFileName: 'SOP_OUM_Proposal_Defence_2026.pdf',
      downloadFileSize: '1.2 MB',
      tags: ['PGR12-1', 'Proposal Defence', 'SOP', 'Turnitin Not Required'],
    ),
    KnowledgeArticle(
      id: 'ka-2',
      title: 'OUM Doctoral Thesis Formatting Guidelines & Checklist (2026 Edition)',
      category: 'Proposal / Thesis Formatting Guide',
      summary:
          'Official institutional thesis manual covering layout, pagination, preliminaries, citation standards, and submission binding.',
      content:
          'The OUM Doctoral Thesis Formatting Manual provides mandatory specifications for all PhD, DBA, EdD, and DN manuscripts:\n\n'
          '• Margins: Left 3.8 cm (binding edge), Right 2.5 cm, Top 2.5 cm, Bottom 2.5 cm.\n'
          '• Line Spacing: 1.5 spacing for main text; single spacing for block quotes, footnotes, and references.\n'
          '• Word Count & Title: Dissertation titles must strictly not exceed 16 words.\n'
          '• Pagination: Roman numerals (i, ii, iii) for preliminary pages; Arabic numerals starting from Chapter 1.',
      downloadFileName: 'OUM_Doctoral_Thesis_Guide_2026.pdf',
      downloadFileSize: '2.8 MB',
      tags: ['Formatting', 'Checklist', 'Manual', 'APA 7'],
    ),
    KnowledgeArticle(
      id: 'ka-3',
      title: 'PGR02 — Procedure for Research Supervisor Change / Addition',
      category: 'Supervisor Nomination & Change',
      summary:
          'Understanding eligibility, administrative timelines, and justifiable criteria for changing or adding doctoral supervisors.',
      content:
          'A doctoral candidate may apply for a change or addition of supervisor under the following conditions:\n\n'
          '• Change in research methodology or specialized empirical focus.\n'
          '• Relocation or retirement of currently appointed supervisor.\n'
          '• Process: Complete PGR02 modal on ORBIT, state academic justification, and submit to Programme Director for faculty review.',
      downloadFileName: 'PGR02_Supervisor_Change_Guidelines.pdf',
      downloadFileSize: '450 KB',
      tags: ['PGR02', 'Supervision', 'Faculty Review'],
    ),
    KnowledgeArticle(
      id: 'ka-4',
      title: 'Viva Voce (PGR12-2) Eligibility & Turnitin Compliance Rule',
      category: 'Viva Voce',
      summary:
          'Comprehensive checklist for final thesis submission, panel examination, and mandatory originality index thresholds.',
      content:
          'Key Viva Voce rules:\n\n'
          '• Prerequisite: Passed Proposal Defence (PGR12-1) and full thesis certified by supervisory committee.\n'
          '• Turnitin Similarity: Must be strictly BELOW 30% (< 30%) with bibliography and matches <=1% excluded.\n'
          '• Governance: Supervisor certifies readiness -> Programme Director endorses -> OUMGC verifies -> PGC & MJPAU appoint examiners.',
      downloadFileName: 'Viva_Voce_Candidate_Preparation_Manual.pdf',
      downloadFileSize: '1.9 MB',
      tags: ['PGR12-2', 'Viva Voce', 'Turnitin <30%'],
    ),
    KnowledgeArticle(
      id: 'ka-5',
      title: 'Official OUM Doctoral Candidature Forms Repository',
      category: 'Forms',
      summary:
          'Direct access to downloadable Word & PDF templates for progress reports, ethics clearance, and correction compliance.',
      content:
          'Downloadable forms:\n'
          '• PGR01 — Supervisor Nomination Template\n'
          '• PGR02 — Supervisor Change / Addition Template\n'
          '• PGR12-1 — Proposal Defence Submission Dossier Checklist\n'
          '• PGR12-2 — Viva Voce Submission Dossier Checklist\n'
          '• PGR11-3 — Proposal Defence Correction Matrix\n'
          '• PGR09-2 — Thesis Viva Correction Compliance Form',
      downloadFileName: 'OUM_Doctoral_Forms_Bundle_2026.zip',
      downloadFileSize: '4.5 MB',
      tags: ['Forms', 'PGR01', 'PGR02', 'PGR12-1', 'PGR12-2', 'PGR11-3', 'PGR09-2'],
    ),
    KnowledgeArticle(
      id: 'ka-6',
      title: 'Frequently Asked Questions: Candidature Duration & Progress Tracking',
      category: 'Frequently Asked Questions',
      summary:
          'Answers to common queries regarding normal vs maximum candidature periods, deferments, and semester progress updates.',
      content:
          'Q: What is the maximum study duration for PhD?\n'
          'A: Normal duration is 3-4 years (6-8 semesters). Maximum duration is 6 years (12 semesters).\n\n'
          'Q: How often must I submit drafts to my supervisors?\n'
          'A: Candidates are expected to submit progress drafts through the Draft Submission Tray at least twice per semester.',
      downloadFileName: 'Doctoral_Candidature_FAQ.pdf',
      downloadFileSize: '620 KB',
      tags: ['FAQ', 'Candidature', 'Study Period'],
    ),
  ];

  final List<CandidateAnnouncement> _announcements = [
    CandidateAnnouncement(
      id: 'ann-1',
      title: 'OUMGC Notice: Proposal Defence Submission Window for November 2026 Cycle',
      category: 'Proposal Defence',
      publishedDate: DateTime(2026, 9, 14),
      summary:
          'Candidates targeting the November Proposal Defence session are advised to submit PGR12-1 before 30 September 2026.',
      fullDetail:
          'All doctoral candidates (PhD, DBA, EdD, DN) in Proposal Stage who have completed draft chapters 1-3 are encouraged to submit PGR12-1 through ORBIT before 30 September 2026 to ensure timely supervisor endorsement and PGC docketing.\n\n'
          'Note: Turnitin similarity report is NOT required for Proposal Defence submissions.',
      isPinned: true,
      isRead: false,
    ),
    CandidateAnnouncement(
      id: 'ann-2',
      title: 'Graduate Workshop: Structural Equation Modeling with SmartPLS & AMOS',
      category: 'Workshops / Briefings',
      publishedDate: DateTime(2026, 9, 10),
      summary:
          'Hands-on workshop for quantitative doctoral researchers on instrument validation, measurement models, and structural equations.',
      fullDetail:
          'Date: 24 October 2026 (Saturday)\nTime: 9:30 AM - 4:30 PM\nSpeaker: Assoc. Prof. Dr. Noraini Ahmad\nMode: Hybrid (Auditorium OUM Main Campus & Zoom).\nRegister via Knowledge Centre link.',
      isPinned: false,
      isRead: true,
    ),
    CandidateAnnouncement(
      id: 'ann-3',
      title: 'Updated Thesis Formatting Template (APA 7th Edition) Now Available',
      category: 'Academic Process',
      publishedDate: DateTime(2026, 9, 01),
      summary:
          'The revised 2026 OUM Doctoral Thesis Word and LaTeX templates with standardized preliminary pages are now available for download.',
      fullDetail:
          'The OUM Graduate Centre has released the updated Microsoft Word (.docx) and LaTeX (.tex) thesis templates compliant with the latest institutional thesis format and APA 7th edition citation standards. Download directly from Knowledge Centre > Proposal / Thesis Formatting Guide.',
      isPinned: false,
      isRead: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
          decoration: const BoxDecoration(
            color: OrbitColors.surface,
            border: Border(bottom: BorderSide(color: OrbitColors.border)),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('RESOURCES & KNOWLEDGE CENTRE', style: OrbitTypography.pageTitle()),
                      const SizedBox(width: 8),
                      const OrbitBadge(label: 'Candidate Resources', variant: OrbitBadgeVariant.primary),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Authoritative guides, templates, official notices, and candidature procedures',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Tabs
        Container(
          color: OrbitColors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: OrbitColors.blueHorizon,
            unselectedLabelColor: OrbitColors.textMuted,
            indicatorColor: OrbitColors.blueHorizon,
            indicatorWeight: 3,
            tabs: const [
              Tab(
                icon: Icon(Icons.menu_book_outlined, size: 18),
                text: 'Knowledge Centre & Guidelines',
              ),
              Tab(
                icon: Icon(Icons.campaign_outlined, size: 18),
                text: 'Candidate Announcements',
              ),
            ],
          ),
        ),

        // Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildKnowledgeCentre(),
              _buildAnnouncementBoard(),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Knowledge Centre
  // ---------------------------------------------------------------------------
  Widget _buildKnowledgeCentre() {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _articles.where((a) {
      final matchesCat = _selectedKnowledgeCategory == 'All Categories' || a.category == _selectedKnowledgeCategory;
      final matchesQuery = query.isEmpty ||
          a.title.toLowerCase().contains(query) ||
          a.summary.toLowerCase().contains(query) ||
          a.content.toLowerCase().contains(query) ||
          a.tags.any((t) => t.toLowerCase().contains(query));
      return matchesCat && matchesQuery;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search & Filter Card
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search knowledge centre (e.g., PGR12-1, Turnitin, formatting, checklist, viva)...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: OrbitColors.blueHorizon),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () => setState(() => _searchController.clear()),
                                )
                              : null,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedKnowledgeCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                        items: _knowledgeCategories.map((cat) {
                          return DropdownMenuItem(
                            value: cat,
                            child: Text(cat, style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _selectedKnowledgeCategory = v ?? 'All Categories'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Articles Count
          Text(
            'Showing ${filtered.length} Resource Articles & Guides',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Articles List
          ...filtered.map((art) {
            final isExpanded = _expandedArticleId == art.id;

            return Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
              child: OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                            borderRadius: OrbitSpacing.borderRadiusMd,
                          ),
                          child: const Icon(Icons.article_outlined, color: OrbitColors.blueHorizon, size: 20),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      art.title,
                                      style: OrbitTypography.sectionTitle().copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  OrbitBadge(label: art.category, variant: OrbitBadgeVariant.secondary),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                art.summary,
                                style: OrbitTypography.body(color: OrbitColors.textSecondary).copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Expanded Content
                    if (isExpanded) ...[
                      const Divider(height: OrbitSpacing.lg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Text(
                          art.content,
                          style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.sm),
                      Wrap(
                        spacing: 6,
                        children: art.tags
                            .map((t) => Chip(
                                  label: Text(t, style: const TextStyle(fontSize: 11)),
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ))
                            .toList(),
                      ),
                    ],

                    const Divider(height: OrbitSpacing.lg),

                    // Card Actions
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => setState(() => _expandedArticleId = isExpanded ? null : art.id),
                          icon: Icon(isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18),
                          label: Text(isExpanded ? 'Show Less' : 'Read Full Guide'),
                        ),
                        const Spacer(),
                        if (art.downloadFileName != null)
                          ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Downloading ${art.downloadFileName}...')),
                              );
                            },
                            icon: const Icon(Icons.download_rounded, size: 14),
                            label: Text('Download (${art.downloadFileSize ?? "PDF"})'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.surfaceSubdued,
                              foregroundColor: OrbitColors.textPrimary,
                              elevation: 0,
                              side: const BorderSide(color: OrbitColors.border),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Candidate Announcements Board
  // ---------------------------------------------------------------------------
  Widget _buildAnnouncementBoard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Categories
          Row(
            children: [
              Text('ANNOUNCEMENT BOARD', style: OrbitTypography.subsectionTitle()),
              const Spacer(),
              const OrbitBadge(label: '3 Active Notices', variant: OrbitBadgeVariant.primary),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Announcements List
          ..._announcements.map((ann) {
            final isExpanded = _expandedAnnouncementId == ann.id;

            return Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
              child: OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ann.isPinned
                                ? OrbitColors.blueHorizon.withValues(alpha: 0.1)
                                : OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusMd,
                          ),
                          child: Icon(
                            ann.isPinned ? Icons.push_pin_rounded : Icons.campaign_rounded,
                            color: ann.isPinned ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ann.title,
                                      style: OrbitTypography.sectionTitle().copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (ann.isPinned) ...[
                                    const OrbitBadge(label: 'Pinned', variant: OrbitBadgeVariant.primary),
                                    const SizedBox(width: 6),
                                  ],
                                  OrbitBadge(label: ann.category, variant: OrbitBadgeVariant.secondary),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Published: ${ann.publishedDate.day}/${ann.publishedDate.month}/${ann.publishedDate.year}',
                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ann.summary,
                                style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Expanded Detail
                    if (isExpanded) ...[
                      const Divider(height: OrbitSpacing.lg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Text(
                          ann.fullDetail,
                          style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.45),
                        ),
                      ),
                    ],

                    const Divider(height: OrbitSpacing.lg),

                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => setState(() => _expandedAnnouncementId = isExpanded ? null : ann.id),
                          icon: Icon(isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18),
                          label: Text(isExpanded ? 'Hide Details' : 'View Full Announcement'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
