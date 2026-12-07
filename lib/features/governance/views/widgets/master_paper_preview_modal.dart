import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/services/master_paper_exporter.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../models/master_committee_paper.dart';
import '../../view_models/governance_view_model.dart';
import 'master_paper_table_templates.dart';

/// Modal dialog displaying the consolidated Master Committee Paper with A4 layout,
/// window management, DOCX/PDF export, Print, DEC-403 version locking, and individual case presentation drill-down.
class MasterPaperPreviewModal extends StatefulWidget {
  const MasterPaperPreviewModal({
    super.key,
    required this.paper,
    required this.viewModel,
    this.onFinalise,
  });

  final MasterCommitteePaper paper;
  final GovernanceViewModel viewModel;
  final void Function(MasterCommitteePaper paper)? onFinalise;

  static Future<void> show(
    BuildContext context, {
    required MasterCommitteePaper paper,
    required GovernanceViewModel viewModel,
    void Function(MasterCommitteePaper paper)? onFinalise,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => MasterPaperPreviewModal(
        paper: paper,
        viewModel: viewModel,
        onFinalise: onFinalise,
      ),
    );
  }

  @override
  State<MasterPaperPreviewModal> createState() => _MasterPaperPreviewModalState();
}

/// Supported document viewing modes for Master Paper on-screen workspace.
enum DocumentViewMode {
  fitWidth,
  fitPage,
  zoom100,
}

class _MasterPaperPreviewModalState extends State<MasterPaperPreviewModal> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _mainPaperKey = GlobalKey();
  final Map<String, GlobalKey> _sectionKeys = {};

  bool _isLandscape = false;
  late MasterCommitteePaper _currentPaper;

  DocumentViewMode _viewMode = DocumentViewMode.fitPage;
  double _zoomScale = 1.0;
  bool _userExplicitlySelectedMode = false;

  @override
  void initState() {
    super.initState();
    _currentPaper = widget.paper;
    for (final sec in _currentPaper.sections) {
      _sectionKeys[sec.id] = GlobalKey();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = _currentPaper.isLocked;
    final isPgc = _currentPaper.committee == CommitteeType.pgc;
    final disposedCount = widget.viewModel.pgcDisposedCasesCount;
    final totalCount = widget.viewModel.pgcTotalScheduledCases;
    final pendingCount = widget.viewModel.pgcPendingCasesCount;
    final isMjpauSubmitted = widget.viewModel.isMjpauSubmitted(cycleCode: _currentPaper.cycleCode);
    final isPgcClosed = widget.viewModel.isPgcDeliberationClosed;

    final isMjpauDecided = widget.viewModel.isMjpauDecided(
          cycleCode: _currentPaper.cycleCode,
          faculty: _currentPaper.facultyName,
        ) ||
        _currentPaper.status.contains('Approved by MJPAU') ||
        _currentPaper.status == 'Keputusan MJPAU Direkodkan';
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(_currentPaper.cycleCode);

    final String modalSubtitle;
    final String statusBadgeLabel;
    final OrbitBadgeVariant statusBadgeVariant;

    if (isPgc) {
      if (isMjpauDecided) {
        modalSubtitle = '${_currentPaper.cycleCode} • Concluded & Locked under MJPAU $meetingNum • Transferred to Past Papers Archive';
        statusBadgeLabel = 'Concluded & Locked ($meetingNum)';
        statusBadgeVariant = OrbitBadgeVariant.success;
      } else if (isLocked) {
        modalSubtitle = '${_currentPaper.cycleCode} • Version ${_currentPaper.version} (Locked Finalised Snapshot) • ${_currentPaper.totalCases} Cases Disposed';
        statusBadgeLabel = '${_currentPaper.version} Finalised Snapshot';
        statusBadgeVariant = OrbitBadgeVariant.success;
      } else {
        modalSubtitle = '${_currentPaper.cycleCode} • Working PGC Paper (Draft) • $disposedCount / $totalCount cases completed ($pendingCount awaiting decision)';
        statusBadgeLabel = 'Working Draft';
        statusBadgeVariant = OrbitBadgeVariant.warning;
      }
    } else {
      if (isMjpauDecided) {
        modalSubtitle = '${_currentPaper.cycleCode} • Approved by MJPAU $meetingNum • Locked & Transferred to Past Papers Archive (${_currentPaper.totalCases} Cases)';
        statusBadgeLabel = 'Approved by MJPAU $meetingNum (Locked)';
        statusBadgeVariant = OrbitBadgeVariant.success;
      } else if (isMjpauSubmitted) {
        modalSubtitle = '${_currentPaper.cycleCode} • Submitted to MJPAU Secretariat • ${_currentPaper.totalCases} Cases';
        statusBadgeLabel = 'Submitted to Secretariat';
        statusBadgeVariant = OrbitBadgeVariant.info;
      } else if (isPgcClosed) {
        modalSubtitle = '${_currentPaper.cycleCode} • Version ${_currentPaper.version} (Draft) • ${_currentPaper.totalCases} Cases Ready for MJPAU';
        statusBadgeLabel = '${_currentPaper.version} Draft Ready';
        statusBadgeVariant = OrbitBadgeVariant.primary;
      } else {
        modalSubtitle = '${_currentPaper.cycleCode} • Menunggu Penutupan PGC • 0 Kes Layak';
        statusBadgeLabel = 'Pending PGC Deliberation';
        statusBadgeVariant = OrbitBadgeVariant.secondary;
      }
    }

    return OrbitWindowModal(
      title: '${_currentPaper.committee.shortLabel} Official Committee Paper — ${_currentPaper.paperReference}',
      subtitle: modalSubtitle,
      initialState: OrbitWindowState.normal,
      versionBadge: _currentPaper.version,
      statusBadge: statusBadgeLabel,
      statusBadgeVariant: statusBadgeVariant,
      onWindowStateChanged: (state) {
        if (!_userExplicitlySelectedMode) {
          setState(() {
            if (state == OrbitWindowState.maximised) {
              _viewMode = DocumentViewMode.fitWidth;
            } else {
              _viewMode = DocumentViewMode.fitPage;
            }
          });
        }
      },
      onOpenPresentationWindow: () {
        PresentationWindowService.openPresentationWindow(
          context,
          type: 'master_agenda',
          documentId: _currentPaper.id,
          version: _currentPaper.version,
          cycleCode: _currentPaper.cycleCode,
          faculty: _currentPaper.facultyName,
        );
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar for Navigation, View Controls, Orientation, and Quick Jumps
          _buildActionToolbar(context),

          // Scrollable Formal Master Paper Canvas (Fluid Responsive Workspace)
          Expanded(
            child: Container(
              color: const Color(0xFFF1F5F9), // Subdued grey backdrop to accentuate paper
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;

                  double canvasWidth;
                  if (_viewMode == DocumentViewMode.fitWidth) {
                    canvasWidth = (availableWidth * 0.95).clamp(860.0, 2600.0);
                  } else if (_viewMode == DocumentViewMode.fitPage) {
                    canvasWidth = _isLandscape ? 1100.0 : 860.0;
                  } else {
                    canvasWidth = (_isLandscape ? 1100.0 : 860.0) * _zoomScale;
                  }

                  return SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: _viewMode == DocumentViewMode.fitWidth ? 14 : OrbitSpacing.lg,
                      vertical: OrbitSpacing.md,
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        width: canvasWidth,
                        padding: const EdgeInsets.all(OrbitSpacing.xl),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Formal Institutional Header
                            _buildInstitutionalHeader(),

                            const SizedBox(height: OrbitSpacing.lg),

                            // Section 1: Main Paper (Bahagian Utama)
                            Container(
                              key: _mainPaperKey,
                              child: _buildMainPaperSection(),
                            ),

                            const SizedBox(height: OrbitSpacing.xl),
                            const Divider(thickness: 2, color: Color(0xFF0F172A)),
                            const SizedBox(height: OrbitSpacing.lg),

                            // Section 2: Lampiran / Appendices with specialized table templates
                            ..._currentPaper.sections.map((sec) {
                              final secKey = _sectionKeys[sec.id] ?? GlobalKey();
                              return Container(
                                key: secKey,
                                margin: const EdgeInsets.only(bottom: OrbitSpacing.xl),
                                child: _buildAppendixSection(sec),
                              );
                            }),

                            const SizedBox(height: OrbitSpacing.xl),

                            // Version history & Audit footer
                            _buildAuditVersionFooter(),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      footer: Container(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
        decoration: const BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isLocked ? Icons.lock_rounded : Icons.cloud_done_outlined,
                  size: 14,
                  color: isLocked ? OrbitColors.blueHorizon : OrbitColors.success,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isLocked
                        ? 'Formal Snapshot Locked (${_currentPaper.version}) by ${_currentPaper.finalisedBy ?? "Secretariat"}'
                        : 'DEC-403 Autosave Active • ${widget.viewModel.lastSavedStatus}',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: OrbitSpacing.sm,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.exportDocx(context, _currentPaper),
                  icon: const Icon(Icons.description_rounded, size: 14, color: Color(0xFF1E3A8A)),
                  label: const Text('Download DOCX', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                ),
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.exportPdf(context, _currentPaper),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 14, color: Color(0xFF0D9488)),
                  label: const Text('Download PDF', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                ),
                OutlinedButton.icon(
                  onPressed: () => MasterPaperExporter.printPaper(context, _currentPaper),
                  icon: const Icon(Icons.print_rounded, size: 14, color: Color(0xFF0F172A)),
                  label: const Text('Print', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                if (isPgc) ...[
                  if (!isLocked) ...[
                    if (disposedCount == totalCount && totalCount > 0)
                      ElevatedButton.icon(
                        onPressed: () {
                          final summary = widget.viewModel.closePgcDeliberation(cycleCode: _currentPaper.cycleCode);
                          if (summary['success'] == true) {
                            setState(() {
                              _currentPaper = widget.viewModel.getMasterPaper(CommitteeType.pgc, cycleCode: _currentPaper.cycleCode);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Sesi PGC berjaya ditutup. ${summary['readyForMjpau']} kes layak dimasukkan ke dalam draf Kertas MJPAU.'),
                                backgroundColor: OrbitColors.success,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        icon: const Icon(Icons.lock_clock_rounded, size: 14),
                        label: const Text('Tutup Deliberasi PGC', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: OrbitColors.warning.withValues(alpha: 0.1),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.pending_actions_rounded, size: 13, color: OrbitColors.warning),
                            const SizedBox(width: 5),
                            Text(
                              '$disposedCount / $totalCount Selesai ($pendingCount Menunggu Keputusan)',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB45309)),
                            ),
                          ],
                        ),
                      ),
                  ] else ...[
                    ElevatedButton.icon(
                      onPressed: () => _showGenerateNewVersionDialogue(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: Text(
                        'Generate New Version (${_currentPaper.version} → V0${int.parse(_currentPaper.version.replaceAll("V", "")) + 1})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ],
                ] else ...[
                  if (isLocked)
                    ElevatedButton.icon(
                      onPressed: () => _showGenerateNewVersionDialogue(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: Text(
                        'Generate New Version (${_currentPaper.version} → V0${int.parse(_currentPaper.version.replaceAll("V", "")) + 1})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- TOOLBAR ---
  Widget _buildActionToolbar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1)),
      ),
      child: Row(
        children: [
          // Section Quick Jump Buttons
          const Text('JUMP TO: ', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(width: 4),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildJumpBtn('Main Paper', () => _scrollToKey(_mainPaperKey)),
                  ..._currentPaper.sections.where((s) => s.caseCount > 0).map((sec) {
                    final key = _sectionKeys[sec.id] ?? GlobalKey();
                    return _buildJumpBtn('${sec.type.presentationAgendaTitle.toUpperCase()} (${sec.caseCount})', () => _scrollToKey(key));
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Document View Controls (Fit Width, Fit Page, 100%, Zoom - / +)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildViewModeBtn(
                  label: 'Fit Width',
                  icon: Icons.fit_screen_rounded,
                  isActive: _viewMode == DocumentViewMode.fitWidth,
                  onTap: () {
                    setState(() {
                      _viewMode = DocumentViewMode.fitWidth;
                      _userExplicitlySelectedMode = true;
                    });
                  },
                ),
                _buildViewModeBtn(
                  label: 'Fit Page',
                  icon: Icons.menu_book_rounded,
                  isActive: _viewMode == DocumentViewMode.fitPage,
                  onTap: () {
                    setState(() {
                      _viewMode = DocumentViewMode.fitPage;
                      _userExplicitlySelectedMode = true;
                    });
                  },
                ),
                _buildViewModeBtn(
                  label: '100%',
                  icon: null,
                  isActive: _viewMode == DocumentViewMode.zoom100 && (_zoomScale - 1.0).abs() < 0.01,
                  onTap: () {
                    setState(() {
                      _viewMode = DocumentViewMode.zoom100;
                      _zoomScale = 1.0;
                      _userExplicitlySelectedMode = true;
                    });
                  },
                ),
                const SizedBox(width: 2),
                IconButton(
                  icon: const Icon(Icons.remove_rounded, size: 14),
                  tooltip: 'Zoom Out',
                  onPressed: () {
                    setState(() {
                      _viewMode = DocumentViewMode.zoom100;
                      _zoomScale = (_zoomScale - 0.1).clamp(0.6, 1.8);
                      _userExplicitlySelectedMode = true;
                    });
                  },
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                ),
                Text(
                  'Zoom: ${(_zoomScale * 100).toInt()}%',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: const Icon(Icons.add_rounded, size: 14),
                  tooltip: 'Zoom In',
                  onPressed: () {
                    setState(() {
                      _viewMode = DocumentViewMode.zoom100;
                      _zoomScale = (_zoomScale + 0.1).clamp(0.6, 1.8);
                      _userExplicitlySelectedMode = true;
                    });
                  },
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Orientation Toggle
          IconButton(
            icon: Icon(_isLandscape ? Icons.stay_current_landscape_rounded : Icons.stay_current_portrait_rounded, size: 18),
            tooltip: _isLandscape ? 'Switch to Portrait A4' : 'Switch to Landscape A4',
            onPressed: () {
              setState(() {
                _isLandscape = !_isLandscape;
              });
            },
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildViewModeBtn({
    required String label,
    IconData? icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: OrbitSpacing.borderRadiusSm,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: isActive ? OrbitColors.blueHorizon : Colors.transparent,
          borderRadius: OrbitSpacing.borderRadiusSm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: isActive ? Colors.white : OrbitColors.textSecondary),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive ? Colors.white : OrbitColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJumpBtn(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitSpacing.borderRadiusSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: OrbitSpacing.borderRadiusSm,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
          ),
        ),
      ),
    );
  }

  // --- FORMAL INSTITUTIONAL HEADER ---
  Widget _buildInstitutionalHeader() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Official OUM Logo
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
                alignment: Alignment.center,
                child: const Text('OUM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _currentPaper.committee == CommitteeType.pgc
                          ? 'JAWATANKUASA AKADEMIK PASCASISWAZAH (PGC) — ${GovernanceMeetingHelper.formatMeetingNumber(_currentPaper.cycleCode).toUpperCase()}'
                          : _currentPaper.headerMjpauText,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.8, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _currentPaper.facultyName.toUpperCase(),
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              // Kategori Box (Makluman, Keputusan, Perbincangan)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: const Color(0xFF94A3B8)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('KATEGORI:', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFF334155))),
                    SizedBox(height: 2),
                    Text('Makluman [  ]', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600)),
                    Text('Keputusan [ X ]', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon)),
                    Text('Perbincangan [ X ]', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: OrbitSpacing.md, color: Color(0xFFCBD5E1)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Rujukan PGC: ${_currentPaper.paperReference} (${_currentPaper.pgcCycleCode})',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
              ),
              Text(
                'Tarikh Mesyuarat PGC: ${_currentPaper.pgcMeetingDate}',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
              ),
              Text(
                'Tarikh Mesyuarat MJPAU: ${_currentPaper.mjpauMeetingDate}',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- MAIN PAPER SECTION ---
  Widget _buildMainPaperSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Official Paper Title
        Center(
          child: Column(
            children: [
              Text(
                _currentPaper.paperTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1.35),
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.lg),

        // 1.0 Objektif (Locked)
        _buildSectionHeader('1.0 OBJEKTIF'),
        _buildParagraph(_currentPaper.objective),

        // 2.0 Kandungan (Locked + Attendance)
        _buildSectionHeader('2.0 KANDUNGAN'),
        _buildParagraph(_currentPaper.background),
        _buildAttendanceSection(),

        // 3.0 Penutup (Locked)
        _buildSectionHeader('3.0 PENUTUP'),
        _buildParagraph(_currentPaper.conclusion),

        const SizedBox(height: OrbitSpacing.md),
        _buildPgcMemberFeedbackSection(),
      ],
    );
  }

  Widget _buildPgcMemberFeedbackSection() {
    final generalFeedback = widget.viewModel.getPgcPaperFeedback(_currentPaper.facultyName, _currentPaper.cycleCode);
    final caseFeedbackList = <MapEntry<String, String>>[];
    for (final sec in _currentPaper.sections) {
      for (final c in sec.cases) {
        final fbs = widget.viewModel.getPgcMemberFeedbackForCase(c.id);
        for (final fb in fbs) {
          caseFeedbackList.add(MapEntry('${c.candidateName} (${c.candidateId})', fb));
        }
      }
    }

    final hasFeedback = generalFeedback.isNotEmpty || caseFeedbackList.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: hasFeedback ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: hasFeedback ? const Color(0xFF86EFAC) : const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasFeedback ? Icons.rate_review_rounded : Icons.info_outline_rounded,
                size: 16,
                color: hasFeedback ? const Color(0xFF16A34A) : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'MAKLUM BALAS & ULASAN PRA-MESYUARAT AHLI JAWATANKUASA PGC',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                    color: hasFeedback ? const Color(0xFF166534) : const Color(0xFF334155),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: hasFeedback ? '${generalFeedback.length + caseFeedbackList.length} Maklum Balas Direkodkan' : 'Tiada Ulasan Pra-Mesyuarat',
                variant: hasFeedback ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasFeedback) ...[
            for (final fb in generalFeedback) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Text(
                        fb,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            for (final entry in caseFeedbackList) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Text(
                        '${entry.key}: ${entry.value}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            const Text(
              'Tiada ulasan atau pindaan direkodkan oleh ahli mesyuarat sebelum deliberasi (Semakan Sedia).',
              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttendanceSection() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kehadiran Ahli Jawatankuasa Akademik Pascasiswazah ${_currentPaper.facultyName} adalah seperti berikut:',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 6),
          ..._currentPaper.presentMembers.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final m = entry.value;
            final roleSuffix = m.role.isNotEmpty ? ' – ${m.role}' : '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text('$idx.', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: Color(0xFF1E293B))),
                  ),
                  Expanded(
                    child: Text(
                      '${m.name}$roleSuffix',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B)),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (_currentPaper.absentMembers.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Tidak Hadir:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF991B1B)),
            ),
            const SizedBox(height: 3),
            ..._currentPaper.absentMembers.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final m = entry.value;
              final reason = m.role.isNotEmpty ? ' (${m.role})' : '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text('$idx.', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: Color(0xFF991B1B))),
                    ),
                    Expanded(
                      child: Text(
                        '${m.name}$reason',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF991B1B)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (_currentPaper.secretariatMembers.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Sekretariat :',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textSecondary),
            ),
            const SizedBox(height: 3),
            ..._currentPaper.secretariatMembers.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontWeight: FontWeight.w900, color: OrbitColors.textSecondary)),
                      Expanded(
                        child: Text(
                          '${m.name} - ${m.role.isNotEmpty ? m.role : "OUM Graduate Centre"}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: OrbitSpacing.md, bottom: 4),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 0.3),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
      child: Text(
        text,
        textAlign: TextAlign.justify,
        style: const TextStyle(fontSize: 11.5, height: 1.45, color: Color(0xFF1E293B)),
      ),
    );
  }

  // --- APPENDIX / LAMPIRAN SECTION ---
  Widget _buildAppendixSection(MasterPaperSection sec) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LAMPIRAN 1',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: OrbitColors.blueHorizon),
                  ),
                  Text(
                    sec.title,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OrbitBadge(
              label: '${sec.caseCount} Permohonan',
              variant: OrbitBadgeVariant.secondary,
            ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.sm),
        MasterPaperTableTemplates(
          section: sec,
          isPrintMode: false,
          onOpenCasePresentation: (c) {
            PresentationWindowService.openPresentationWindow(
              context,
              type: 'paper',
              documentId: c.id,
              version: c.paper.version,
              cycleCode: c.assignedCycleCode,
            );
          },
        ),
      ],
    );
  }

  Widget _buildAuditVersionFooter() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Audit Jejak Versi Dokumen (DEC-403 Version Control): ${_currentPaper.version}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: _currentPaper.isLocked ? 'Locked Finalised Snapshot' : 'Editable Working Draft',
                variant: _currentPaper.isLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.info,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Kertas ini disusun dan disahkan secara automatik oleh Modul Pengurusan Jawatankuasa ORBIT. Sebarang pindaan selepas pengesahan muktamad akan menghasilkan versi baharu yang tidak memadam versi terdahulu.',
            style: TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }

  // --- GENERATE NEW VERSION DIALOGUE (DEC-403 Governance) ---
  void _showGenerateNewVersionDialogue(BuildContext context) {
    final currentVer = _currentPaper.version;
    final nextVerNum = int.parse(currentVer.replaceAll('V', '')) + 1;
    final nextVer = 'V0$nextVerNum';

    const controlledReasons = [
      'Clerical Correction',
      'Verification Correction',
      'Authorised Post-Meeting Amendment',
      'Other — reason mandatory',
    ];

    String selectedReason = controlledReasons.first;
    final customReasonController = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.refresh_rounded, color: OrbitColors.blueHorizon, size: 22),
                const SizedBox(width: 8),
                Text(
                  'Generate New Version ($currentVer → $nextVer)',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'KAWALAN GOVERNANS & AUDIT VERSI (DEC-403):',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFF1E40AF)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Versi snapshot $currentVer yang telah dimuktamadkan akan dikekalkan secara kekal dalam log audit. Versi baharu ($nextVer) akan dibuka sebagai draf kerja dengan justifikasi rasmi.',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E3A8A), height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Sebab Penjanaan Versi Baharu (Reason for New Version):',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedReason,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: controlledReasons.map((r) {
                      return DropdownMenuItem<String>(
                        value: r,
                        child: Text(r, style: const TextStyle(fontSize: 12.5)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedReason = val;
                          errorMessage = null;
                        });
                      }
                    },
                  ),
                  if (selectedReason == 'Other — reason mandatory') ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Nyatakan Justifikasi Pindaan (Mandatori):',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: customReasonController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Pembetulan maklumat institusi penyelia luar atas arahan Pengerusi PGC...',
                        errorText: errorMessage,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.all(10),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pegawai Diberi Kuasa: Encik Hafiz bin Yusof (Secretariat Officer)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                        SizedBox(height: 2),
                        Text('Tarikh & Masa: 28 Sep 2026, 05:50 PM', style: TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Batal'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_rounded, size: 16),
                label: Text('Jana Draf $nextVer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onPressed: () {
                  if (selectedReason == 'Other — reason mandatory' && customReasonController.text.trim().isEmpty) {
                    setDialogState(() {
                      errorMessage = 'Sila masukkan justifikasi pindaan.';
                    });
                    return;
                  }

                  Navigator.of(dialogCtx).pop();

                  final result = widget.viewModel.generateNewMasterPaperVersion(
                    paper: _currentPaper,
                    reasonType: selectedReason,
                    customReason: customReasonController.text.trim(),
                    authorisedOfficer: 'Encik Hafiz bin Yusof (Secretariat Officer)',
                  );

                  if (result['success'] == true) {
                    setState(() {
                      _currentPaper = result['newPaper'] as MasterCommitteePaper;
                    });
                    widget.onFinalise?.call(_currentPaper);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Draf Kertas Kerja Versi $nextVer berjaya dijana. Versi $currentVer kekal disimpan dalam arkib.'),
                        backgroundColor: OrbitColors.success,
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
