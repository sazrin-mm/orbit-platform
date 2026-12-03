import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_button.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_toast.dart';

/// MUNIRA AI Agent Management, Knowledge Upgrading & Escalation Desk.
///
/// Handles MUNIRA's system settings, knowledge base ingestion, trending question
/// analytics, and the human intervention queue for bounced inquiries so MUNIRA can learn.
class MuniraAiManagementView extends StatefulWidget {
  const MuniraAiManagementView({
    super.key,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final VoidCallback? onNavigateBack;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<MuniraAiManagementView> createState() => _MuniraAiManagementViewState();
}

class _MuniraAiManagementViewState extends State<MuniraAiManagementView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<Map<String, dynamic>> _trendingQuestions = [
    {
      'question': 'How many external assessors does a supervisor need to propose for PhD Proposal Defence? / Berapakah bilangan penilai luar yang perlu dicadangkan oleh penyelia untuk Proposal Defence PhD?',
      'category': 'PGR12-1 Policy / Dasar PGR12-1',
      'frequency': 142,
      'resolutionRate': '98.5%',
      'accuracy': 'High (Policy Gated: Min 3) / Tepat (Syarat Min 3)',
    },
    {
      'question': 'What is the maximum supervision capacity under MQA regulations for PhD candidates? / Apakah kapasiti penyeliaan maksimum di bawah peraturan MQA bagi calon PhD?',
      'category': 'Supervision Rules / Peraturan Penyeliaan',
      'frequency': 118,
      'resolutionRate': '95.2%',
      'accuracy': 'High (Max 10 as Main) / Tepat (Maks 10 Utama)',
    },
    {
      'question': 'How do I submit Form PGR02 to change my supervisor due to retirement? / Bagaimanakah cara menghantar Borang PGR02 untuk menukar penyelia akibat persaraan?',
      'category': 'PGR02 Workflow / Aliran Kerja PGR02',
      'frequency': 95,
      'resolutionRate': '92.0%',
      'accuracy': 'High (Standard Step-by-Step) / Tepat (Panduan Langkah demi Langkah)',
    },
    {
      'question': 'What are the required indexing standards for graduation under Faculty of Business? / Apakah piawaian pengindeksan penerbitan untuk pengijazahan di bawah Fakulti Perniagaan?',
      'category': 'Publication Governance / Tadbir Urus Penerbitan',
      'frequency': 88,
      'resolutionRate': '89.4%',
      'accuracy': 'Medium (Scopus / MyCite criteria) / Sederhana (Kriteria Scopus / MyCite)',
    },
  ];

  final List<Map<String, dynamic>> _escalatedQueries = [
    {
      'id': 'ESC-2026-042',
      'studentName': 'Zainab binti Abu Bakar (CAND-8815)',
      'timestamp': 'Today, 10:14 AM',
      'question': 'My main supervisor has been on medical leave for 4 months and cannot sign my PGR12-1 form. Can the co-supervisor sign alone? / Penyelia utama saya telah bercuti sakit selama 4 bulan dan tidak dapat menandatangani borang PGR12-1. Bolehkah penyelia bersama menandatanganinya sahaja?',
      'aiDraftAnswer': 'Under Section 4.2 of OUM Postgraduate Guidelines, a Co-Supervisor can endorse if authorized by Dean of Faculty in writing. / Di bawah Seksyen 4.2 Garis Panduan Pascasiswazah OUM, Penyelia Bersama boleh memperakukan jika diberi kebenaran bertulis oleh Dekan Fakulti.',
      'confidence': '62% (Bounced for Human Approval / Perlu Pengesahan Urus Setia)',
      'status': 'Pending Human Review',
    },
    {
      'id': 'ESC-2026-041',
      'studentName': 'Ahmad Razak bin Ismail (CGS-2022-7719)',
      'timestamp': 'Yesterday, 3:30 PM',
      'question': 'Can I apply for extension of my Viva Voce major corrections beyond the 6-month deadline due to clinical trial data delays? / Bolehkah saya memohon lanjutan tempoh pembetulan major Viva Voce melebihi had 6 bulan disebabkan kelewatan data ujian klinikal?',
      'aiDraftAnswer': 'Major correction extensions require formal Senate Appeal with Dean and Main Supervisor endorsement. / Lanjutan pembetulan major memerlukan Rayuan Senat rasmi dengan sokongan Dekan dan Penyelia Utama.',
      'confidence': '58% (Bounced for Human Approval / Perlu Pengesahan Urus Setia)',
      'status': 'Pending Human Review',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    Row(
                      children: [
                        Text(
                          'MUNIRA AI Agent Command & Learning Centre / Pusat Kawalan AI MUNIRA',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                        ),
                        const SizedBox(width: 10),
                        const OrbitBadge(
                          label: 'Bilingual AI: EN | BM',
                          variant: OrbitBadgeVariant.primary,
                        ),
                        const SizedBox(width: 6),
                        const OrbitBadge(
                          label: 'AI v2.4 Active',
                          variant: OrbitBadgeVariant.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Configure agent parameters, ingest new regulations, monitor question intelligence, and resolve bounced queries bilingually (English & Bahasa Melayu) so MUNIRA learns.',
                      style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // High-level Metrics
          Row(
            children: [
              Expanded(child: _buildMetricCard('Questions Resolved', '1,842', '92.4% Automated resolution', Icons.auto_awesome, OrbitColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Bounced to Human', '${_escalatedQueries.length}', 'Awaiting verification', Icons.help_center_outlined, OrbitColors.warning)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Knowledge Articles', '68 Docs', 'Last indexed: 2 hrs ago', Icons.library_books_outlined, OrbitColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricCard('Avg Response Latency', '1.2s', 'Gemini 1.5 Pro Flash Engine', Icons.speed_outlined, OrbitColors.secondary)),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // Tabs
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: OrbitColors.primary,
            unselectedLabelColor: OrbitColors.textSecondary,
            indicatorColor: OrbitColors.primary,
            tabs: const [
              Tab(icon: Icon(Icons.question_answer_outlined), text: 'Escalation Queue (Bounced)'),
              Tab(icon: Icon(Icons.insights_outlined), text: 'Trending Question Analytics'),
              Tab(icon: Icon(Icons.upload_file_outlined), text: 'Knowledge Base Upgrading'),
              Tab(icon: Icon(Icons.settings_suggest_outlined), text: 'Agent Persona Settings'),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),

          SizedBox(
            height: 520,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildEscalationQueueTab(),
                _buildQuestionAnalyticsTab(),
                _buildKnowledgeUpgradingTab(),
                _buildAgentSettingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEscalationQueueTab() {
    return OrbitCard(
      title: 'Human Intervention Queue (Queries Requiring OUMGC Verification)',
      subtitle: 'Questions where confidence fell below policy threshold. Approving answers immediately injects verified knowledge into MUNIRA.',
      padding: EdgeInsets.zero,
      child: ListView.separated(
        itemCount: _escalatedQueries.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _escalatedQueries[index];
          return Padding(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OrbitColors.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.support_agent_rounded, color: OrbitColors.warning, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          OrbitBadge(label: item['id'], variant: OrbitBadgeVariant.secondary),
                          const SizedBox(width: 8),
                          Text(item['studentName'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
                          const Spacer(),
                          Text(item['timestamp'], style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(item['question'], style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary).copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.auto_awesome, size: 14, color: OrbitColors.primary),
                                const SizedBox(width: 6),
                                Text('MUNIRA Draft Answer (${item['confidence']}):', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.bold, color: OrbitColors.primary)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(item['aiDraftAnswer'], style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  children: [
                    OrbitButton(
                      label: 'Approve & Train',
                      variant: OrbitButtonVariant.primary,
                      icon: Icons.check_circle_outline,
                      onPressed: () {
                        setState(() {
                          _escalatedQueries.removeAt(index);
                        });
                        OrbitToast.show(
                          context,
                          message: 'Answer approved! Response sent to student and synthesized into MUNIRA fine-tuning knowledge.',
                          type: OrbitToastType.success,
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    OrbitButton(
                      label: 'Edit Guidance',
                      variant: OrbitButtonVariant.secondary,
                      icon: Icons.edit_outlined,
                      onPressed: () {
                        OrbitToast.show(context, message: 'Opening editorial drawer for ${item['id']}', type: OrbitToastType.info);
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuestionAnalyticsTab() {
    return OrbitCard(
      title: 'Top Inquired Topics & Analytical Intelligence',
      subtitle: 'Most frequent inquiries asked by candidates and academic supervisors in the last 30 days.',
      padding: EdgeInsets.zero,
      child: ListView.separated(
        itemCount: _trendingQuestions.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final q = _trendingQuestions[index];
          return Padding(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: OrbitColors.primary.withOpacity(0.08),
                  child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: OrbitColors.primary)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(q['question'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          OrbitBadge(label: q['category'], variant: OrbitBadgeVariant.secondary),
                          const SizedBox(width: 10),
                          Text('Frequency: ${q['frequency']} queries', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                          const SizedBox(width: 10),
                          Text('Resolution: ${q['resolutionRate']}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary).copyWith(color: OrbitColors.success, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
                OrbitBadge(label: q['accuracy'], variant: OrbitBadgeVariant.primary),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildKnowledgeUpgradingTab() {
    return OrbitCard(
      title: 'Knowledge Base Upgrading & Semantic Indexing',
      subtitle: 'Ingest institutional circulars, Senate minutes, and MQA standards for real-time vector search retrieval.',
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_upload_outlined, size: 40, color: OrbitColors.primary),
                      const SizedBox(height: 8),
                      Text('Upload New Senate Circular or Regulation (PDF / DOCX)', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('Files are parsed, chunked, and embedded into ORBIT Vector Store', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                      const SizedBox(height: 12),
                      OrbitButton(
                        label: 'Browse Files to Ingest',
                        variant: OrbitButtonVariant.secondary,
                        icon: Icons.add_circle_outline,
                        onPressed: () {
                          OrbitToast.show(context, message: 'Document ingested and vectorized successfully.', type: OrbitToastType.success);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),
          Text('Recently Ingested Institutional Documents:', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('2026_Senate_Postgraduate_Regulations_v4.pdf'),
            subtitle: const Text('Ingested 2 days ago · 412 Chunks · Vector Status: Synchronized'),
            trailing: const OrbitBadge(label: 'Active', variant: OrbitBadgeVariant.success),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('MQA_Standards_Doctoral_Degree_Supervision_Capacity.pdf'),
            subtitle: const Text('Ingested 1 week ago · 185 Chunks · Vector Status: Synchronized'),
            trailing: const OrbitBadge(label: 'Active', variant: OrbitBadgeVariant.success),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentSettingsTab() {
    return OrbitCard(
      title: 'MUNIRA Agent Behavior & Guardrails Configuration',
      subtitle: 'Tune persona parameters, tone, response constraints, and privacy safeguards.',
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Agent Persona & Tone:', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
                    const SizedBox(height: 4),
                    Text('Current: Formal Academic, Authoritative OUM Institutional Voice, Empathetic to Scholars', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
                  ],
                ),
              ),
              const OrbitBadge(label: 'Strict Policy Guardrails: ON', variant: OrbitBadgeVariant.success),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text('Underlying AI Foundation Model: Gemini 1.5 Pro Flash (Fine-Tuned on OUM Academic Governance Corpus)', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
          const SizedBox(height: 8),
          Text('Bilingual Processing Engine: English & Bahasa Melayu Dual-Language Active (Dwibahasa)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: OrbitColors.primary)),
          const SizedBox(height: 8),
          Text('Confidence Threshold for Automated Answering: 75% (Below 75% automatically routed to Escalation Queue)', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
          const SizedBox(height: 8),
          Text('Data Privacy & FERPA Compliance: Sensitive candidate student records redacted in inference tokens', style: const TextStyle(fontSize: 13, color: OrbitColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String subtitle, IconData icon, Color color) {
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold).copyWith(fontWeight: FontWeight.bold, color: color)),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
