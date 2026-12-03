import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_card.dart';

class DocumentChapterItem {
  const DocumentChapterItem({
    required this.title,
    required this.pageRange,
    this.isVerified = true,
  });

  final String title;
  final String pageRange;
  final bool isVerified;
}

class DocumentChapter {
  const DocumentChapter({
    required this.chapterNumber,
    required this.title,
    required this.pageNumber,
    this.isVerified = true,
  });

  final int chapterNumber;
  final String title;
  final int pageNumber;
  final bool isVerified;

  DocumentChapterItem toItem() => DocumentChapterItem(
        title: 'Chapter $chapterNumber: $title',
        pageRange: 'Page $pageNumber',
        isVerified: isVerified,
      );
}

/// Reusable integrated Document Vault / Manuscript Reader for ORBIT.
///
/// Supports chapters navigation, zoom controls, page flipping, fullscreen,
/// and document download/print actions.
class AcademicDocumentViewer extends StatefulWidget {
  const AcademicDocumentViewer({
    super.key,
    required this.documentTitle,
    required this.candidateName,
    this.programme = 'Doctor of Business Administration (DBA)',
    this.candidateId,
    this.documentType = 'Proposal',
    this.totalPageCount = 42,
    this.totalPages,
    this.chapters = const [
      DocumentChapterItem(title: 'Chapter 1: Introduction', pageRange: 'Pages 1 – 15'),
      DocumentChapterItem(title: 'Chapter 2: Literature Review', pageRange: 'Pages 16 – 30'),
      DocumentChapterItem(title: 'Chapter 3: Methodology', pageRange: 'Pages 31 – 42'),
    ],
    this.documentContent,
    this.fileName = 'OUM_CANDIDATE_RESEARCH_PROPOSAL.pdf',
    this.onDownload,
    this.onPrint,
  });

  final String documentTitle;
  final String candidateName;
  final String programme;
  final String? candidateId;
  final String documentType;
  final int totalPageCount;
  final int? totalPages;
  final dynamic chapters;
  final Widget? documentContent;
  final String fileName;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  State<AcademicDocumentViewer> createState() => _AcademicDocumentViewerState();
}

class _AcademicDocumentViewerState extends State<AcademicDocumentViewer> {
  int _selectedChapterIndex = 0;
  int _currentPage = 1;
  int _zoomPercent = 100;
  bool _isFullscreen = false;

  List<DocumentChapterItem> get _effectiveChapters {
    final ch = widget.chapters;
    if (ch is List<DocumentChapterItem>) return ch;
    if (ch is List<DocumentChapter>) return ch.map((c) => c.toItem()).toList();
    return const [];
  }

  int get _effectiveTotalPages => widget.totalPages ?? widget.totalPageCount;

  void _zoomIn() {
    if (_zoomPercent < 200) {
      setState(() => _zoomPercent += 15);
    }
  }

  void _zoomOut() {
    if (_zoomPercent > 70) {
      setState(() => _zoomPercent -= 15);
    }
  }

  void _nextPage() {
    if (_currentPage < _effectiveTotalPages) {
      setState(() => _currentPage++);
    }
  }

  void _prevPage() {
    if (_currentPage > 1) {
      setState(() => _currentPage--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.menu_book_rounded, color: OrbitColors.blueHorizon, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Candidate ${widget.documentType} Document Vault',
                          style: OrbitTypography.sectionTitle(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Integrated online reading desk for Candidate ${widget.candidateName}’s doctoral ${widget.documentType.toLowerCase()}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: widget.onDownload ??
                        () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: OrbitColors.blueHorizon,
                              content: Text('Downloading ${widget.fileName}...'),
                            ),
                          );
                        },
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: Text('Download Full ${widget.documentType}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF091E42),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: widget.onPrint ??
                        () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: OrbitColors.surfaceSubdued,
                              content: Text('Preparing ${widget.fileName} for print spool...'),
                            ),
                          );
                        },
                    icon: const Icon(Icons.print_outlined, size: 16),
                    label: Text('Print ${widget.documentType}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.textPrimary,
                      side: const BorderSide(color: OrbitColors.border),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Main Viewer Body: Left Chapters Sidebar + Right Manuscript Reader
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 850;

              if (!isWide) {
                return Column(
                  children: [
                    _buildChaptersSidebar(isVertical: false),
                    const SizedBox(height: OrbitSpacing.md),
                    _buildManuscriptReader(),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Chapters Column
                  SizedBox(
                    width: 240,
                    child: _buildChaptersSidebar(isVertical: true),
                  ),
                  const SizedBox(width: OrbitSpacing.lg),
                  // Manuscript Content Column
                  Expanded(
                    child: _buildManuscriptReader(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChaptersSidebar({required bool isVertical}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.documentType.toUpperCase()} CHAPTERS',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: OrbitColors.textMuted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _effectiveChapters.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final chapter = _effectiveChapters[index];
            final isSelected = index == _selectedChapterIndex;

            return InkWell(
              onTap: () => setState(() => _selectedChapterIndex = index),
              borderRadius: OrbitSpacing.borderRadiusMd,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF091E42) : OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(
                    color: isSelected ? const Color(0xFF091E42) : OrbitColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            chapter.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white : OrbitColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            chapter.pageRange,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? Colors.white.withValues(alpha: 0.7) : OrbitColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (chapter.isVerified)
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: isSelected ? const Color(0xFF00C7B5) : OrbitColors.success,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildManuscriptReader() {
    final scale = _zoomPercent / 100.0;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        children: [
          // Reader Top Controls Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                // Filename & Page count label
                Text(
                  '${widget.fileName} (Page $_currentPage of $_effectiveTotalPages)',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.textSecondary,
                  ),
                ),

                // Controls: Zoom, Page arrows, Fullscreen, Format Badge
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Zoom Controls
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: _zoomOut,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              child: Icon(Icons.remove, size: 14),
                            ),
                          ),
                          Text(
                            '$_zoomPercent%',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                          InkWell(
                            onTap: _zoomIn,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              child: Icon(Icons.add, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Page Navigation
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: _prevPage,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Icon(Icons.chevron_left, size: 16),
                            ),
                          ),
                          Text(
                            'Page $_currentPage',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                          InkWell(
                            onTap: _nextPage,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Icon(Icons.chevron_right, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Fullscreen
                    InkWell(
                      onTap: () => setState(() => _isFullscreen = !_isFullscreen),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Text(
                          _isFullscreen ? 'RESTORE' : 'FULLSCREEN',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Engine Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'OUM-PDF v2.5',
                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Manuscript Paper Page
          Container(
            height: _isFullscreen ? 680 : 480,
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topCenter,
                child: Container(
                  width: 650,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: widget.documentContent ?? _buildDefaultManuscriptContent(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultManuscriptContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          widget.documentTitle.toUpperCase(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            height: 1.4,
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        Text(
          'By ${widget.candidateName} · ${widget.programme} · Open University Malaysia',
          style: const TextStyle(
            fontSize: 11,
            fontStyle: FontStyle.italic,
            color: Color(0xFF64748B),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        const Divider(color: Color(0xFFCBD5E1), thickness: 1.5),
        const SizedBox(height: 16),
        Text(
          'CHAPTER ${_selectedChapterIndex + 1}: ${widget.chapters[_selectedChapterIndex].title.split(':').last.trim().toUpperCase()}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'In contemporary cloud and educational computing environments, organizations and academic institutions frequently face vendor lock-in constraints and localized resource bottlenecks when operating on single public platforms. This doctoral research introduces an automated orchestration engine that spans federated sovereign cloud networks, providing a cohesive substrate that optimizes container workloads dynamically.',
          style: TextStyle(fontSize: 12, height: 1.7, color: Color(0xFF334155)),
          textAlign: TextAlign.justify,
        ),
        const SizedBox(height: 14),
        const Text(
          'Using neural telemetry analytics, the engine predicts impending cloud latency increases and shifts microservice stateful elements to adjacent cloud regions proactively. This addresses key gaps in current scheduling strategies that are primarily reactive.',
          style: TextStyle(fontSize: 12, height: 1.7, color: Color(0xFF334155)),
          textAlign: TextAlign.justify,
        ),
        const SizedBox(height: 14),
        const Text(
          'The research methodology employs a multi-phase empirical validation protocol across Malaysian institutional datacentres and open hybrid nodes. Quantitative instrumentation logs latency, throughput, and failover survivability under simulated denial conditions.',
          style: TextStyle(fontSize: 12, height: 1.7, color: Color(0xFF334155)),
          textAlign: TextAlign.justify,
        ),
      ],
    );
  }
}
