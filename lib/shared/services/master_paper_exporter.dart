import 'package:flutter/material.dart';
import '../../features/governance/models/governance_models.dart';
import '../../features/governance/models/master_committee_paper.dart';
import 'exporter/paper_exporter.dart';
import 'master_paper_pdf_builder.dart';

/// Service to handle DOCX, PDF and Print export for Master Committee Papers
/// with native mixed orientation and clean Word print layout settings.
class MasterPaperExporter {
  /// Export Master Committee Paper as editable Word document (.doc / .docx compatible)
  static void exportDocx(BuildContext context, MasterCommitteePaper paper) {
    final filename = '${paper.id}_${paper.version}.doc';
    final content = _generateDocumentHtml(paper, isPrintMode: false);

    exportFileToBrowser(
      filename: filename,
      content: content,
      mimeType: 'application/msword;charset=utf-8',
    );

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.description_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Dokumen Word ($filename) berjaya dimuat turun (Download DOCX complete).',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Export Master Committee Paper as authentic binary PDF document (.pdf)
  static Future<void> exportPdf(BuildContext context, MasterCommitteePaper paper) async {
    final filename = '${paper.id}_${paper.version}.pdf';
    final pdfBytes = await MasterPaperPdfBuilder.buildPdfBytes(paper);

    exportBytesToBrowser(
      filename: filename,
      bytes: pdfBytes,
      mimeType: 'application/pdf',
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Dokumen PDF ($filename) berjaya dimuat turun (Genuine PDF generated).',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0D9488),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Trigger Browser / System Print using isolated document frame
  static void printPaper(BuildContext context, MasterCommitteePaper paper) {
    final htmlContent = _generateDocumentHtml(paper, isPrintMode: true);
    final success = printHtmlDocument(htmlContent, title: '${paper.paperReference} - ${paper.canonicalPaperTitle}');

    ScaffoldMessenger.of(context).clearSnackBars();
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.print_rounded, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Membuka dialog cetakan dokumen rasmi A4 (Formal A4 Print initiated).',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // --- HTML / WORD CONTENT GENERATOR WITH MIXED ORIENTATION ---
  static String _generateDocumentHtml(MasterCommitteePaper paper, {bool isPrintMode = false}) {
    final buffer = StringBuffer();
    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:w="urn:schemas-microsoft-com:office:word" xmlns="http://www.w3.org/TR/REC-html40">');
    buffer.writeln('<head><meta charset="utf-8"><title>${paper.paperReference} - ${paper.canonicalPaperTitle}</title>');
    
    // Word Document View Settings for normal Print Layout and 100% zoom
    buffer.writeln('<!--[if gte mso 9]><xml>');
    buffer.writeln('<w:WordDocument>');
    buffer.writeln('  <w:View>Print</w:View>');
    buffer.writeln('  <w:Zoom>100</w:Zoom>');
    buffer.writeln('  <w:DoNotOptimizeForBrowser/>');
    buffer.writeln('</w:WordDocument>');
    buffer.writeln('</xml><![endif]-->');

    buffer.writeln('<style>');
    // Section 1: Portrait (Main Paper)
    buffer.writeln('@page Section1 { size: 595.3pt 841.9pt; margin: 1.0in 1.0in 1.0in 1.0in; mso-page-orientation: portrait; mso-header-margin: 36pt; mso-footer-margin: 36pt; }');
    buffer.writeln('div.Section1 { page: Section1; }');
    // Section 2: Landscape (Lampiran 1)
    buffer.writeln('@page Section2 { size: 841.9pt 595.3pt; margin: 0.8in 0.8in 0.8in 0.8in; mso-page-orientation: landscape; mso-header-margin: 36pt; mso-footer-margin: 36pt; }');
    buffer.writeln('div.Section2 { page: Section2; mso-break-type: section-break; }');
    
    buffer.writeln('@media print {');
    buffer.writeln('  html, body { width: 100%; margin: 0 !important; padding: 0 !important; background: #fff !important; color: #000 !important; font-family: "Segoe UI", Arial, Helvetica, sans-serif; font-size: 10pt; line-height: 1.4; -webkit-print-color-adjust: exact; print-color-adjust: exact; }');
    buffer.writeln('  .no-print { display: none !important; }');
    buffer.writeln('  .page-break { page-break-before: always; break-before: page; }');
    buffer.writeln('}');
    
    buffer.writeln('body { font-family: "Segoe UI", Arial, Helvetica, sans-serif; font-size: 10pt; line-height: 1.45; color: #111; background-color: #fff; margin: 0; padding: 0; box-sizing: border-box; }');
    buffer.writeln('h1 { font-size: 11.5pt; text-align: center; font-weight: 800; margin-top: 6pt; margin-bottom: 6pt; color: #000; line-height: 1.35; page-break-after: avoid; mso-pagination: widow-orphan; }');
    buffer.writeln('h3 { font-size: 10pt; font-weight: 800; margin-top: 10pt; margin-bottom: 3pt; color: #000; text-transform: uppercase; page-break-after: avoid; break-after: avoid; mso-pagination: widow-orphan; }');
    buffer.writeln('p { margin: 4pt 0 6pt 0; text-align: justify; font-size: 9.5pt; line-height: 1.4; }');
    buffer.writeln('table { width: 100%; border-collapse: collapse; margin-top: 6pt; margin-bottom: 10pt; font-size: 8.5pt; page-break-inside: auto; break-inside: auto; }');
    buffer.writeln('thead { display: table-header-group; }');
    buffer.writeln('tfoot { display: table-footer-group; }');
    buffer.writeln('tr { page-break-inside: avoid; break-inside: avoid; page-break-after: auto; break-after: auto; mso-yfti-irow: auto; }');
    buffer.writeln('tr.header-row { page-break-inside: avoid; break-inside: avoid; page-break-after: avoid; mso-yfti-firstrow: yes; repeat-header: yes; }');
    buffer.writeln('th, td { border: 1px solid #000; padding: 4pt 5pt; vertical-align: top; word-wrap: break-word; }');
    buffer.writeln('th { background-color: #f1f5f9 !important; font-weight: 700; color: #000; text-align: left; }');
    buffer.writeln('.header-box { border: 1px solid #000; padding: 6pt 8pt; background-color: #fff; margin-bottom: 10pt; box-sizing: border-box; page-break-inside: avoid; break-inside: avoid; }');
    buffer.writeln('.header-table { width: 100%; border-collapse: collapse; border: none; margin: 0; }');
    buffer.writeln('.header-table td { border: none; padding: 2pt 4pt; vertical-align: middle; }');
    buffer.writeln('.cv-link { color: #1e3a8a; font-weight: 700; text-decoration: underline; }');
    buffer.writeln('.attendance-section { background-color: #f8fafc; border: 1px solid #cbd5e1; padding: 6pt 8pt; margin: 6pt 0; page-break-inside: avoid; }');
    buffer.writeln('.lampiran-header-block { page-break-inside: avoid; break-inside: avoid; page-break-after: avoid; break-after: avoid; margin-bottom: 6pt; }');
    buffer.writeln('.lampiran-title { font-size: 11pt; font-weight: 800; color: #000; margin-bottom: 2pt; text-align: left; page-break-after: avoid; mso-pagination: widow-orphan; }');
    buffer.writeln('.lampiran-subtitle { font-size: 9.5pt; font-weight: 700; color: #334155; margin-top: 0; margin-bottom: 4pt; text-align: left; page-break-after: avoid; }');
    buffer.writeln('.footer-text { font-size: 7.5pt; color: #64748b; text-align: right; margin-top: 8pt; }');
    buffer.writeln('</style></head><body>');

    if (isPrintMode) {
      buffer.writeln('<div class="no-print" style="position:fixed; top:12px; right:16px; z-index:99999; background:#0f172a; color:#fff; padding:10px 18px; border-radius:8px; box-shadow:0 6px 20px rgba(0,0,0,0.3); display:flex; gap:12px; align-items:center; font-family:\'Segoe UI\',Arial,Helvetica,sans-serif;">');
      buffer.writeln('  <span style="font-size:12px; font-weight:600; color:#94a3b8;">ORBIT &bull; Kertas Kerja Rasmi A4</span>');
      buffer.writeln('  <button id="orbit-print-now-btn" onclick="window.focus(); window.print();" style="background:#1e3a8a; color:#fff; border:1px solid #3b82f6; padding:8px 16px; border-radius:6px; font-weight:bold; cursor:pointer; font-size:13px; display:inline-flex; align-items:center; gap:6px;">🖨️ Cetak Dokumen / Print Now</button>');
      buffer.writeln('  <button onclick="window.close();" style="background:#334155; color:#cbd5e1; border:none; padding:8px 12px; border-radius:6px; font-weight:600; cursor:pointer; font-size:12px;">Tutup / Close</button>');
      buffer.writeln('</div>');
    }

    // =========================================================
    // SECTION 1: MAIN PAPER (A4 PORTRAIT)
    // =========================================================
    buffer.writeln('<div class="Section1" style="padding: 18mm 15mm;">');

    // Locked Official OUM MJPAU Header Box
    buffer.writeln('<div class="header-box">');
    buffer.writeln('<table class="header-table">');
    buffer.writeln('<tr>');
    buffer.writeln('<td style="width:15%; text-align:left;"><div style="width:44px; height:44px; background:#1e3a8a; color:#fff; font-weight:900; font-size:15pt; display:flex; align-items:center; justify-content:center; text-align:center; line-height:44px;">OUM</div></td>');
    buffer.writeln('<td style="width:60%; text-align:center;">');
    buffer.writeln('<div style="font-size:12pt; font-weight:900; color:#000; letter-spacing:0.5px;">${paper.headerMjpauText}</div>');
    buffer.writeln('<div style="font-size:9.5pt; font-weight:700; color:#334155;">${paper.facultyName.toUpperCase()}</div>');
    buffer.writeln('</td>');
    buffer.writeln('<td style="width:25%; text-align:right; border:1px solid #000; padding:3pt 5pt; background:#fff;">');
    buffer.writeln('<div style="font-size:7.5pt; font-weight:800; color:#000; margin-bottom:2pt;">KATEGORI:</div>');
    buffer.writeln('<div style="font-size:8pt;">Makluman [ &nbsp; ]</div>');
    buffer.writeln('<div style="font-size:8pt; font-weight:800; color:#000;">Keputusan [ X ]</div>');
    buffer.writeln('<div style="font-size:8pt;">Perbincangan [ X ]</div>');
    buffer.writeln('</td>');
    buffer.writeln('</tr>');
    buffer.writeln('</table>');
    buffer.writeln('</div>');

    // Official Title
    buffer.writeln('<h1>${paper.canonicalPaperTitle}</h1>');
    buffer.writeln('<hr style="border:0; border-top:1px solid #000; margin:6pt 0 10pt 0;">');

    // 1.0 Objektif (Locked institutional text)
    buffer.writeln('<h3>1.0 OBJEKTIF</h3>');
    buffer.writeln('<p>${paper.objective}</p>');

    // 2.0 Kandungan (Locked institutional text + Numbered Attendance)
    buffer.writeln('<h3>2.0 KANDUNGAN</h3>');
    buffer.writeln('<p>${paper.background}</p>');

    // Attendance List
    buffer.writeln('<div class="attendance-section">');
    buffer.writeln('<div style="font-weight:700; font-size:9pt; margin-bottom:4pt;">Kehadiran Ahli Jawatankuasa Akademik Pascasiswazah ${paper.facultyName} adalah seperti berikut:</div>');
    buffer.writeln('<ol style="margin:2pt 0 4pt 16pt; padding:0; font-size:9pt;">');
    for (final m in paper.presentMembers) {
      final roleSuffix = m.role.isNotEmpty ? ' &ndash; ${m.role}' : '';
      buffer.writeln('<li><strong>${m.name}</strong>$roleSuffix</li>');
    }
    buffer.writeln('</ol>');
    if (paper.absentMembers.isNotEmpty) {
      buffer.writeln('<div style="font-weight:700; font-size:9pt; color:#991b1b; margin-top:4pt;">Tidak Hadir:</div>');
      buffer.writeln('<ol style="margin:2pt 0 4pt 16pt; padding:0; font-size:9pt; color:#991b1b;">');
      for (final m in paper.absentMembers) {
        final reason = m.role.isNotEmpty ? ' (${m.role})' : '';
        buffer.writeln('<li><strong>${m.name}</strong>$reason</li>');
      }
      buffer.writeln('</ol>');
    }
    if (paper.secretariatMembers.isNotEmpty) {
      buffer.writeln('<div style="font-weight:700; font-size:9pt; color:#334155; margin-top:4pt;">Sekretariat :</div>');
      buffer.writeln('<ul style="margin:2pt 0 2pt 16pt; padding:0; font-size:9pt; color:#334155; list-style-type:square;">');
      for (final m in paper.secretariatMembers) {
        buffer.writeln('<li>${m.name} - ${m.role.isNotEmpty ? m.role : "OUM Graduate Centre"}</li>');
      }
      buffer.writeln('</ul>');
    }
    buffer.writeln('</div>');

    // 3.0 Penutup (Locked institutional text)
    buffer.writeln('<h3>3.0 PENUTUP</h3>');
    buffer.writeln('<p>${paper.conclusion}</p>');

    buffer.writeln('<div class="footer-text">${paper.runningFooterText}</div>');
    buffer.writeln('</div>'); // End Section 1

    // =========================================================
    // SECTION 2: LAMPIRAN 1 (A4 LANDSCAPE)
    // =========================================================
    buffer.writeln('<div class="Section2 page-break" style="padding: 15mm 12mm;">');

    for (final sec in paper.sections) {
      if (sec.cases.isEmpty) continue;

      buffer.writeln('<div class="lampiran-header-block" style="margin-top: 10pt;">');
      buffer.writeln('<div class="lampiran-title">LAMPIRAN 1</div>');
      buffer.writeln('<div class="lampiran-subtitle">${sec.title.toUpperCase()}</div>');
      buffer.writeln('</div>');

      buffer.writeln('<table>');

      if (sec.type == MasterPaperSectionType.pelantikanPenyelia || sec.type == MasterPaperSectionType.penambahanPenyelia) {
        buffer.writeln('<thead><tr class="header-row"><th style="width:30px; text-align:center;">BIL</th><th style="width:24%;">BUTIRAN PELAJAR</th><th style="width:12%; text-align:center;">PROGRAM</th><th style="width:32%;">TAJUK KAJIAN</th><th>CADANGAN PENYELIA</th></tr></thead>');
        buffer.writeln('<tbody>');
        int caseIdx = 1;
        for (final c in sec.cases) {
          final sups = c.paper.supervisors;
          final supsHtml = sups.isEmpty
              ? 'Penyelia OUM'
              : sups.asMap().entries.map((entry) {
                  final sIdx = entry.key + 1;
                  final s = entry.value;
                  final roleTag = s.role.isNotEmpty
                      ? s.role
                      : (sIdx == 1 ? 'PENYELIA 1' : 'PENYELIA $sIdx');
                  return _formatSupervisorHtml(s, roleTag);
                }).join('<br><br>');

          final repeatIndicator = c.isRepeatExam ? '<br><span style="color:#991b1b; font-weight:bold;">(${c.repeatExamIndicator})</span>' : '';

          buffer.writeln('<tr>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">$caseIdx</td>');
          buffer.writeln('<td><strong>${c.candidateName}</strong><br><small style="color:#334155;">${c.candidateId}<br>INTAKE: ${c.intake}</small>$repeatIndicator</td>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">${c.programmeShortForm}</td>');
          buffer.writeln('<td>${c.paper.activeTitle}<br><small style="color:#64748b;">Word Count: ${c.paper.wordCount}</small></td>');
          buffer.writeln('<td>$supsHtml</td>');
          buffer.writeln('</tr>');
          caseIdx++;
        }
        buffer.writeln('</tbody>');
      } else if (sec.type == MasterPaperSectionType.pertukaranPenyelia) {
        buffer.writeln('<thead><tr class="header-row"><th style="width:30px; text-align:center;">BIL</th><th style="width:20%;">BUTIRAN PELAJAR</th><th style="width:10%; text-align:center;">PROGRAM</th><th style="width:28%;">TAJUK KAJIAN</th><th style="width:18%;">PENYELIA SEMASA</th><th>CADANGAN PENYELIA BAHARU</th></tr></thead>');
        buffer.writeln('<tbody>');
        int caseIdx = 1;
        for (final c in sec.cases) {
          final proposedSup = c.paper.supervisors.firstOrNull;
          final proposedSupHtml = proposedSup != null ? _formatSupervisorHtml(proposedSup, 'LANTIKAN BAHARU') : '';
          final prevTitle = c.paper.previousResearchTitle.isNotEmpty ? '<small style="color:#64748b;">TAJUK TERDAHULU: ${c.paper.previousResearchTitle}</small><br>' : '';
          final justification = c.paper.academicJustification.isNotEmpty
              ? '<br><small style="color:#334155;"><em>Sebab Pertukaran: ${c.paper.academicJustification}</em></small>'
              : '';

          buffer.writeln('<tr>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">$caseIdx</td>');
          buffer.writeln('<td><strong>${c.candidateName}</strong><br><small style="color:#334155;">${c.candidateId}<br>INTAKE: ${c.intake}</small>$justification</td>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">${c.programmeShortForm}</td>');
          buffer.writeln('<td>$prevTitle<strong>TAJUK TERKINI:</strong> ${c.paper.activeTitle}<br><small style="color:#64748b;">Word Count: ${c.paper.wordCount}</small></td>');
          buffer.writeln('<td><strong>${c.previousSupervisor ?? "Prof. Dr. Ismail bin Zakaria"}</strong><br><small style="color:#475569;">Open University Malaysia<br>(Bidang: Pengurusan / Perniagaan)</small></td>');
          buffer.writeln('<td>$proposedSupHtml</td>');
          buffer.writeln('</tr>');
          caseIdx++;
        }
        buffer.writeln('</tbody>');
      } else {
        // PD and Viva examiners with 3-column architecture
        final isPdSection = sec.type == MasterPaperSectionType.pelantikanPenilaiPd;
        final col1Header = isPdSection ? 'PENILAI 1' : (sec.type == MasterPaperSectionType.pelantikanPemeriksaViva ? 'PEMERIKSA 1' : 'PENILAI / PEMERIKSA 1');
        final col2Header = isPdSection ? 'PENILAI 2' : (sec.type == MasterPaperSectionType.pelantikanPemeriksaViva ? 'PEMERIKSA 2' : 'PENILAI / PEMERIKSA 2');
        final col3Header = isPdSection ? 'PENILAI 3' : (sec.type == MasterPaperSectionType.pelantikanPemeriksaViva ? 'PEMERIKSA 3' : 'PENILAI / PEMERIKSA 3');

        buffer.writeln('<thead><tr class="header-row"><th style="width:30px; text-align:center;">BIL</th><th style="width:18%;">BUTIRAN PELAJAR</th><th style="width:8%; text-align:center;">PROGRAM</th><th style="width:24%;">TAJUK KAJIAN</th><th style="width:13%;">PENYELIA</th><th style="width:12%;">$col1Header</th><th style="width:12%;">$col2Header</th><th style="width:13%;">$col3Header</th></tr></thead>');
        buffer.writeln('<tbody>');
        int caseIdx = 1;
        for (final c in sec.cases) {
          final progUpper = c.programmeShortForm.toUpperCase();
          final progFullUpper = c.programme.toUpperCase();
          final isPhd = progUpper.contains('PHD') ||
              progFullUpper.contains('PHD') ||
              progFullUpper.contains('DOCTOR OF PHILOSOPHY');
          final isTwoExaminers = !isPhd &&
              (progUpper == 'DBA' ||
                  progUpper == 'EDD' ||
                  progUpper == 'DN' ||
                  progUpper.contains('MASTER') ||
                  progFullUpper.contains('MASTER'));

          final nominees = c.paper.examinerNominees;
          final internalNominee = nominees.where((n) => !n.isExternal && !n.isNotApplicable).firstOrNull ??
              nominees.where((n) => !n.isExternal).firstOrNull;
          final externalNominees = nominees.where((n) => n.isExternal && !n.isNotApplicable).toList();

          // Penilai / Pemeriksa 1 (Internal)
          final p1 = isPdSection
              ? ((internalNominee != null && internalNominee.nominationStatus == 'DIPERAKUKAN PGC')
                  ? _formatNomineeHtml(internalNominee)
                  : '<span style="font-style:italic; color:#64748b;">— (Belum Dilantik — Semasa Deliberasi PGC)</span>')
              : (internalNominee != null ? _formatNomineeHtml(internalNominee) : (nominees.isNotEmpty ? _formatNomineeHtml(nominees.first) : '-'));

          // Penilai / Pemeriksa 2 (External)
          String p2;
          final pool = c.paper.proposedExternalAssessors;
          final hasPgcDecided = c.pgcOutcome != null;
          if (isPdSection) {
            final firstEndorsed = hasPgcDecided ? pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').firstOrNull : null;
            if (firstEndorsed != null) {
              p2 = _formatNomineeHtml(firstEndorsed);
            } else if (isPhd) {
              p2 = pool.isNotEmpty
                  ? _formatNomineeHtml(pool.first)
                  : '<span style="font-style:italic; color:#64748b;">— (Belum Dilantik — Semasa Deliberasi PGC)</span>';
            } else if (pool.isNotEmpty) {
              p2 = pool.map((n) => _formatNomineeHtml(n)).join('<br><div style="margin: 3pt 0; border-top: 1px dashed #cbd5e1;"></div>');
            } else if (externalNominees.isNotEmpty) {
              p2 = _formatNomineeHtml(externalNominees.first);
            } else {
              p2 = '-';
            }
          } else if (isTwoExaminers) {
            if (pool.isNotEmpty) {
              final selected = pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').firstOrNull;
              if (selected != null) {
                p2 = _formatNomineeHtml(selected);
              } else {
                p2 = pool.map((n) => _formatNomineeHtml(n)).join('<br><div style="margin: 3pt 0; border-top: 1px dashed #cbd5e1;"></div>');
              }
            } else if (externalNominees.isNotEmpty) {
              p2 = _formatNomineeHtml(externalNominees.first);
            } else if (nominees.length > 1) {
              p2 = _formatNomineeHtml(nominees[1]);
            } else {
              p2 = '-';
            }
          } else {
            // PhD Viva: Penilai 2 is External Nominee 1
            if (pool.isNotEmpty) {
              p2 = _formatNomineeHtml(pool[0]);
            } else if (externalNominees.isNotEmpty) {
              p2 = _formatNomineeHtml(externalNominees.first);
            } else if (nominees.length > 1) {
              p2 = _formatNomineeHtml(nominees[1]);
            } else {
              p2 = '-';
            }
          }

          // Penilai / Pemeriksa 3 (PhD External 2 or Tidak Berkaitan for EDD/DBA/DN/Master)
          String p3;
          if (isPdSection) {
            final endorsed = hasPgcDecided ? pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').toList() : <ExaminerNominee>[];
            final secondEndorsed = endorsed.length > 1 ? endorsed[1] : null;
            if (isTwoExaminers) {
              p3 = '<span style="font-style:italic; color:#64748b;">TIDAK BERKAITAN</span>';
            } else if (secondEndorsed != null) {
              p3 = _formatNomineeHtml(secondEndorsed);
            } else if (isPhd) {
              final candidatesForP3 = endorsed.isEmpty ? pool.skip(1).toList() : pool.where((n) => n.nominationStatus != 'DIPERAKUKAN PGC').toList();
              p3 = candidatesForP3.isNotEmpty
                  ? candidatesForP3.map((n) => _formatNomineeHtml(n)).join('<br><div style="margin: 3pt 0; border-top: 1px dashed #cbd5e1;"></div>')
                  : '<span style="font-style:italic; color:#64748b;">— (Belum Dilantik — Semasa Deliberasi PGC)</span>';
            } else {
              p3 = '<span style="font-style:italic; color:#64748b;">TIDAK BERKAITAN</span>';
            }
          } else if (isTwoExaminers) {
            p3 = '<span style="font-style:italic; color:#64748b;">TIDAK BERKAITAN</span>';
          } else {
            if (pool.length > 1) {
              p3 = _formatNomineeHtml(pool[1]);
            } else if (externalNominees.length > 1) {
              p3 = _formatNomineeHtml(externalNominees[1]);
            } else if (nominees.length > 2) {
              p3 = _formatNomineeHtml(nominees[2]);
            } else {
              p3 = '<span style="font-style:italic; color:#64748b;">— (Cadangan Penilai Luar 2)</span>';
            }
          }

          final supName = c.paper.supervisors.isNotEmpty ? '${c.paper.supervisors.first.name}, OUM' : 'Penyelia OUM';
          final repeatIndicator = c.isRepeatExam ? '<br><span style="color:#991b1b; font-weight:bold;">(${c.repeatExamIndicator})</span>' : '';

          buffer.writeln('<tr>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">$caseIdx</td>');
          buffer.writeln('<td><strong>${c.candidateName}</strong><br><small style="color:#334155;">${c.candidateId}<br>INTAKE: ${c.intake}</small>$repeatIndicator</td>');
          buffer.writeln('<td style="text-align:center; font-weight:bold;">${c.programmeShortForm}</td>');
          buffer.writeln('<td>${c.paper.activeTitle}<br><small style="color:#64748b;">Word Count: ${c.paper.wordCount}</small></td>');
          buffer.writeln('<td><strong>$supName</strong></td>');
          buffer.writeln('<td>$p1</td>');
          buffer.writeln('<td>$p2</td>');
          buffer.writeln('<td>$p3</td>');
          buffer.writeln('</tr>');
          caseIdx++;
        }
        buffer.writeln('</tbody>');
      }
      buffer.writeln('</table>');
      buffer.writeln('<div class="footer-text">${paper.runningFooterText}</div>');
    }

    buffer.writeln('</div>'); // End Section 2

    if (isPrintMode) {
      buffer.writeln('<script>');
      buffer.writeln('  function triggerPrint() {');
      buffer.writeln('    try {');
      buffer.writeln('      window.focus();');
      buffer.writeln('      window.print();');
      buffer.writeln('    } catch (e) {');
      buffer.writeln('      console.error("Auto-print error:", e);');
      buffer.writeln('    }');
      buffer.writeln('  }');
      buffer.writeln('  window.addEventListener("DOMContentLoaded", function() {');
      buffer.writeln('    if (document.fonts && document.fonts.ready) {');
      buffer.writeln('      document.fonts.ready.then(function() {');
      buffer.writeln('        setTimeout(triggerPrint, 250);');
      buffer.writeln('      });');
      buffer.writeln('    } else {');
      buffer.writeln('      window.addEventListener("load", function() {');
      buffer.writeln('        setTimeout(triggerPrint, 350);');
      buffer.writeln('      });');
      buffer.writeln('    }');
      buffer.writeln('  });');
      buffer.writeln('</script>');
    }
    buffer.writeln('</body></html>');
    return buffer.toString();
  }

  static String _formatSupervisorHtml(AcademicSupervisor sup, String tag) {
    final instDisplay = sup.affiliation == 'Internal OUM' ? 'OUM' : sup.institutionName;
    final nameDisplay = (sup.isExternal && sup.cvUrl.isNotEmpty)
        ? '<a class="cv-link" href="${sup.cvUrl}" target="_blank">${sup.name}, $instDisplay</a>'
        : '<strong>${sup.name}, $instDisplay</strong>';

    final expertiseDisplay = sup.expertise.isNotEmpty ? '<br><small style="color:#475569;">(Bidang: ${sup.expertise})</small>' : '';
    return '$nameDisplay$expertiseDisplay';
  }

  static String _formatNomineeHtml(ExaminerNominee ex) {
    if (ex.isNotApplicable) {
      return '<span style="font-style:italic; color:#64748b;">TIDAK BERKAITAN</span>';
    }
    final inst = ex.institution.contains('Open University Malaysia') ? 'OUM' : ex.institution;
    final nameDisplay = (ex.isExternal && ex.cvUrl.isNotEmpty)
        ? '<a class="cv-link" href="${ex.cvUrl}" target="_blank">${ex.name}, $inst</a>'
        : '<strong>${ex.name}, $inst</strong>';

    final expertiseDisplay = ex.expertise.isNotEmpty ? '<br><small style="color:#475569;">(Bidang: ${ex.expertise})</small>' : '';
    final statusDisplay = ex.nominationStatus.isNotEmpty
        ? '<br><small style="color:#0284c7; font-weight:bold;">[${ex.nominationStatus}]</small>'
        : '';
    return '$nameDisplay$expertiseDisplay$statusDisplay';
  }

  /// Exposed for testing and preview verification
  static String generateDocumentHtmlForTest(MasterCommitteePaper paper, {bool isPrintMode = false}) {
    return _generateDocumentHtml(paper, isPrintMode: isPrintMode);
  }
}
