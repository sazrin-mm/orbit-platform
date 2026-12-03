import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_button.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_toast.dart';

/// Internal Knowledge Centre View for research materials, guidelines, and toolkits.
///
/// Transferred from the former "Resources & Knowledge centre" inside Digital Library.
class KnowledgeCentreView extends StatefulWidget {
  const KnowledgeCentreView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<KnowledgeCentreView> createState() => _KnowledgeCentreViewState();
}

class _KnowledgeCentreViewState extends State<KnowledgeCentreView> {
  String _selectedCategory = 'All Resources';
  String _searchQuery = '';

  final List<Map<String, dynamic>> _resources = [
    {
      'title': 'OUM Thesis & Dissertation Formatting Manual (APA 7th Edition)',
      'category': 'Academic Writing & Formatting',
      'type': 'Guidebook (PDF)',
      'updated': 'Jan 2026',
      'views': '1,420 views',
      'description': 'Comprehensive structural and citation standards required for OUM postgraduate thesis submissions.',
    },
    {
      'title': 'Research Methodology Toolkit: Quantitative & Qualitative Designs',
      'category': 'Research Toolkits',
      'type': 'Toolkit & Templates',
      'updated': 'Dec 2025',
      'views': '980 views',
      'description': 'Sampling formulas, instrument validation rubrics, and thematic analysis templates for doctoral research.',
    },
    {
      'title': 'Proposal Defence Masterclass: Slide Design & Panel Q&A Preparation',
      'category': 'Defence & Viva Preparation',
      'type': 'Video & Slides',
      'updated': 'Feb 2026',
      'views': '2,150 views',
      'description': 'Recorded colloquium on delivering impactful 20-minute proposal defences with sample question sets.',
    },
    {
      'title': 'Viva Voce Examination Protocols & Defence Simulation',
      'category': 'Defence & Viva Preparation',
      'type': 'Video Series',
      'updated': 'Mar 2026',
      'views': '1,890 views',
      'description': 'Step-by-step walkthrough of oral examination procedures, chairperson opening, and dealing with major revisions.',
    },
    {
      'title': 'Publishing in High-Impact Journals: Scopus & WoS Strategies',
      'category': 'Publishing & Indexing',
      'type': 'Webinar Recording',
      'updated': 'Nov 2025',
      'views': '3,410 views',
      'description': 'Insights from chief editors on navigating peer review, avoiding predatory publishers, and writing convincing cover letters.',
    },
    {
      'title': 'Statistical Analysis Software Guide: SPSS, SmartPLS 4 & AMOS',
      'category': 'Research Toolkits',
      'type': 'Tutorial Suite',
      'updated': 'Feb 2026',
      'views': '1,640 views',
      'description': 'Practical walk-throughs for structural equation modelling, mediation-moderation testing, and reporting.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _resources.where((r) {
      if (_selectedCategory != 'All Resources' && r['category'] != _selectedCategory) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = r['title'].toString().toLowerCase().contains(q) ||
            r['description'].toString().toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onNavigateBack ?? () => widget.onNavigateToRoute?.call('home'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Postgraduate Knowledge Centre & Learning Resources',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Curated institutional research toolkits, webinars, formatting standards, and colloquium archives for doctoral scholars.',
                      style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Filters
          OrbitCard(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search knowledge centre resources...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedCategory,
                  items: const [
                    DropdownMenuItem(value: 'All Resources', child: Text('All Resources')),
                    DropdownMenuItem(value: 'Academic Writing & Formatting', child: Text('Academic Writing & Formatting')),
                    DropdownMenuItem(value: 'Research Toolkits', child: Text('Research Toolkits')),
                    DropdownMenuItem(value: 'Defence & Viva Preparation', child: Text('Defence & Viva Preparation')),
                    DropdownMenuItem(value: 'Publishing & Indexing', child: Text('Publishing & Indexing')),
                  ],
                  onChanged: (v) => setState(() => _selectedCategory = v ?? 'All Resources'),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),

          // Cards Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 2.2,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final item = filtered[index];
              return OrbitCard(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        OrbitBadge(label: item['category'], variant: OrbitBadgeVariant.secondary),
                        const Spacer(),
                        OrbitBadge(label: item['type'], variant: OrbitBadgeVariant.primary),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['title'],
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item['description'],
                      style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text('${item['views']} · ${item['updated']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                        const Spacer(),
                        OrbitButton(
                          label: 'Open Resource',
                          variant: OrbitButtonVariant.secondary,
                          icon: Icons.open_in_new,
                          onPressed: () {
                            OrbitToast.show(context, message: 'Opening ${item['title']}', type: OrbitToastType.info);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
