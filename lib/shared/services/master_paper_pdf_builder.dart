import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../features/governance/models/governance_models.dart';
import '../../features/governance/models/master_committee_paper.dart';

/// Service to build authentic binary PDF documents from MasterCommitteePaper models
/// with mixed orientation:
/// - Main Paper: A4 Portrait
/// - Lampiran 1: A4 Landscape
class MasterPaperPdfBuilder {
  /// Generates genuine binary PDF bytes (PDF 1.4 / 1.7 standard)
  static Future<Uint8List> buildPdfBytes(MasterCommitteePaper paper) async {
    final doc = pw.Document(
      title: '${paper.paperReference} - ${paper.canonicalPaperTitle}',
      author: 'Open University Malaysia (OUM)',
      creator: 'ORBIT Academic Governance Platform',
    );

    const portraitMargin = pw.EdgeInsets.symmetric(horizontal: 36.0, vertical: 36.0);
    const landscapeMargin = pw.EdgeInsets.symmetric(horizontal: 28.0, vertical: 28.0);

    // ==========================================
    // SECTION 1: MAIN PAPER (A4 PORTRAIT)
    // ==========================================
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: portraitMargin,
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 8),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  paper.runningFooterText,
                  style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Halaman ${context.pageNumber} / ${context.pagesCount}',
                  style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            // Locked Official OUM MJPAU Header Box
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1.0),
                color: PdfColors.white,
              ),
              padding: const pw.EdgeInsets.all(6),
              margin: const pw.EdgeInsets.only(bottom: 12),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Container(
                    width: 44,
                    height: 44,
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.blue900,
                    ),
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      'OUM',
                      style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 14),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          paper.headerMjpauText,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: PdfColors.black),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          paper.facultyName.toUpperCase(),
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.black, width: 0.5),
                      color: PdfColors.white,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('KATEGORI:', style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Makluman [   ]', style: const pw.TextStyle(fontSize: 7)),
                        pw.Text('Keputusan [ X ]', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Perbincangan [ X ]', style: const pw.TextStyle(fontSize: 7)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Official Paper Title
            pw.Center(
              child: pw.Text(
                paper.canonicalPaperTitle,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black, lineSpacing: 1.2),
              ),
            ),
            pw.SizedBox(height: 14),

            // 1.0 Objektif (Locked institutional text)
            _buildSectionHeader('1.0 OBJEKTIF'),
            pw.Paragraph(
              text: paper.objective,
              style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 1.35),
            ),
            pw.SizedBox(height: 8),

            // 2.0 Kandungan (Locked institutional text + Numbered Attendance)
            _buildSectionHeader('2.0 KANDUNGAN'),
            pw.Paragraph(
              text: paper.background,
              style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 1.35),
            ),
            pw.SizedBox(height: 6),

            // Attendance Section
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                color: PdfColors.grey50,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Kehadiran Ahli Jawatankuasa Akademik Pascasiswazah ${paper.facultyName} adalah seperti berikut:',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  ...paper.presentMembers.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final m = entry.value;
                    final roleSuffix = m.role.isNotEmpty ? ' - ${m.role}' : '';
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.SizedBox(width: 16, child: pw.Text('$idx.', style: const pw.TextStyle(fontSize: 8.5))),
                          pw.Expanded(
                            child: pw.Text('${m.name}$roleSuffix', style: const pw.TextStyle(fontSize: 8.5)),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (paper.absentMembers.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text('Tidak Hadir:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.red900)),
                    pw.SizedBox(height: 2),
                    ...paper.absentMembers.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final m = entry.value;
                      final reason = m.role.isNotEmpty ? ' (${m.role})' : '';
                      return pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.SizedBox(width: 16, child: pw.Text('$idx.', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.red900))),
                            pw.Expanded(
                              child: pw.Text('${m.name}$reason', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.red900)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (paper.secretariatMembers.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text('Sekretariat :', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    ...paper.secretariatMembers.map((m) => pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 2),
                          child: pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.SizedBox(width: 16, child: pw.Text('-', style: const pw.TextStyle(fontSize: 8.5))),
                              pw.Expanded(
                                child: pw.Text(
                                  '${m.name} - ${m.role.isNotEmpty ? m.role : "OUM Graduate Centre"}',
                                  style: const pw.TextStyle(fontSize: 8.5),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 10),

            // 3.0 Penutup (Locked institutional text)
            _buildSectionHeader('3.0 PENUTUP'),
            pw.Paragraph(
              text: paper.conclusion,
              style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 1.35),
            ),
          ];
        },
      ),
    );

    // ==========================================
    // SECTION 2: LAMPIRAN 1 (A4 LANDSCAPE)
    // ==========================================
    for (final sec in paper.sections) {
      if (sec.cases.isEmpty) continue;

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: landscapeMargin,
          footer: (pw.Context context) {
            return pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(top: 8),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    paper.runningFooterText,
                    style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                  ),
                  pw.Text(
                    'Halaman ${context.pageNumber} / ${context.pagesCount}',
                    style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                  ),
                ],
              ),
            );
          },
          build: (pw.Context context) {
            return [
              // Formal Lampiran 1 Header
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'LAMPIRAN 1',
                          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                        pw.Text(
                          sec.title.toUpperCase(),
                          style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                      ],
                    ),
                    pw.Text(
                      '${paper.facultyName} | ${paper.paperReference}',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),

              // Appendix Table by category
              if (sec.type == MasterPaperSectionType.pelantikanPenyelia ||
                  sec.type == MasterPaperSectionType.penambahanPenyelia)
                _buildPdfSupervisorTable(sec)
              else if (sec.type == MasterPaperSectionType.pertukaranPenyelia)
                _buildPdfSupervisorChangeTable(sec)
              else
                _buildPdfExaminerTable(sec),
            ];
          },
        ),
      );
    }

    return doc.save();
  }

  static pw.Widget _buildSectionHeader(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 4, bottom: 2),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
      ),
    );
  }

  static pw.Widget _buildPdfSupervisorTable(MasterPaperSection sec) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(24),
        1: const pw.FlexColumnWidth(2.5),
        2: const pw.FixedColumnWidth(65),
        3: const pw.FlexColumnWidth(3.5),
        4: const pw.FlexColumnWidth(3.5),
      },
      children: [
        // Table Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildThCell('BIL', align: pw.TextAlign.center),
            _buildThCell('BUTIRAN PELAJAR'),
            _buildThCell('PROGRAM', align: pw.TextAlign.center),
            _buildThCell('TAJUK KAJIAN'),
            _buildThCell('CADANGAN PENYELIA'),
          ],
        ),
        // Rows
        ...sec.cases.asMap().entries.map((e) {
          final idx = e.key + 1;
          final c = e.value;
          final sups = c.paper.supervisors;

          return pw.TableRow(
            children: [
              _buildTdCell('$idx', align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.candidateName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8)),
                    pw.Text(c.candidateId, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                    pw.Text('INTAKE: ${c.intake}', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey800)),
                    if (c.isRepeatExam)
                      pw.Text('(${c.repeatExamIndicator})', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: PdfColors.red900)),
                  ],
                ),
              ),
              _buildTdCell(c.programmeShortForm, align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.paper.activeTitle, style: const pw.TextStyle(fontSize: 8, lineSpacing: 1.2)),
                    pw.SizedBox(height: 2),
                    pw.Text('Word Count: ${c.paper.wordCount}', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (sups.isEmpty)
                      pw.Text('Penyelia OUM', style: const pw.TextStyle(fontSize: 7.5))
                    else
                      ...sups.asMap().entries.map((entry) {
                        final sIdx = entry.key + 1;
                        final s = entry.value;
                        final roleTag = s.role.isNotEmpty
                            ? s.role
                            : (sIdx == 1 ? 'PENYELIA 1' : 'PENYELIA $sIdx');
                        return pw.Padding(
                          padding: pw.EdgeInsets.only(top: entry.key > 0 ? 3.0 : 0.0),
                          child: _buildPdfSupervisorLine(s, roleTag),
                        );
                      }),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _buildPdfSupervisorChangeTable(MasterPaperSection sec) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(24),
        1: const pw.FlexColumnWidth(2.2),
        2: const pw.FixedColumnWidth(60),
        3: const pw.FlexColumnWidth(3.2),
        4: const pw.FlexColumnWidth(2.2),
        5: const pw.FlexColumnWidth(3.0),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildThCell('BIL', align: pw.TextAlign.center),
            _buildThCell('BUTIRAN PELAJAR'),
            _buildThCell('PROGRAM', align: pw.TextAlign.center),
            _buildThCell('TAJUK KAJIAN'),
            _buildThCell('PENYELIA SEMASA'),
            _buildThCell('CADANGAN PENYELIA BAHARU'),
          ],
        ),
        ...sec.cases.asMap().entries.map((e) {
          final idx = e.key + 1;
          final c = e.value;
          final proposedSup = c.paper.supervisors.firstOrNull;

          return pw.TableRow(
            children: [
              _buildTdCell('$idx', align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.candidateName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8)),
                    pw.Text(c.candidateId, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                    pw.Text('INTAKE: ${c.intake}', style: const pw.TextStyle(fontSize: 7)),
                    if (c.paper.academicJustification.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text('Sebab: ${c.paper.academicJustification}', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey800)),
                    ],
                  ],
                ),
              ),
              _buildTdCell(c.programmeShortForm, align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (c.paper.previousResearchTitle.isNotEmpty) ...[
                      pw.Text('TAJUK TERDAHULU: ${c.paper.previousResearchTitle}', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                      pw.SizedBox(height: 2),
                    ],
                    pw.Text('TAJUK TERKINI: ${c.paper.activeTitle}', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Word Count: ${c.paper.wordCount}', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.previousSupervisor ?? 'Prof. Dr. Ismail bin Zakaria', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Open University Malaysia', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                    pw.Text('(Bidang: Pengurusan / Perniagaan)', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (proposedSup != null) _buildPdfSupervisorLine(proposedSup, 'LANTIKAN BAHARU'),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _buildPdfExaminerTable(MasterPaperSection sec) {
    final isPd = sec.type == MasterPaperSectionType.pelantikanPenilaiPd;
    final isViva = sec.type == MasterPaperSectionType.pelantikanPemeriksaViva;
    final col1 = isPd ? 'PENILAI 1' : (isViva ? 'PEMERIKSA 1' : 'PENILAI / PEMERIKSA 1');
    final col2 = isPd ? 'PENILAI 2' : (isViva ? 'PEMERIKSA 2' : 'PENILAI / PEMERIKSA 2');
    final col3 = isPd ? 'PENILAI 3' : (isViva ? 'PEMERIKSA 3' : 'PENILAI / PEMERIKSA 3');

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(22),
        1: const pw.FlexColumnWidth(2.0),
        2: const pw.FixedColumnWidth(55),
        3: const pw.FlexColumnWidth(2.6),
        4: const pw.FlexColumnWidth(1.8),
        5: const pw.FlexColumnWidth(2.2),
        6: const pw.FlexColumnWidth(2.2),
        7: const pw.FlexColumnWidth(2.2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildThCell('BIL', align: pw.TextAlign.center),
            _buildThCell('BUTIRAN PELAJAR'),
            _buildThCell('PROGRAM', align: pw.TextAlign.center),
            _buildThCell('TAJUK KAJIAN'),
            _buildThCell('PENYELIA'),
            _buildThCell(col1),
            _buildThCell(col2),
            _buildThCell(col3),
          ],
        ),
        ...sec.cases.asMap().entries.map((e) {
          final idx = e.key + 1;
          final c = e.value;
          final sups = c.paper.supervisors;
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

          final pool = c.paper.proposedExternalAssessors;
          final hasPgcDecided = c.pgcOutcome != null;
          final endorsedFromPool = hasPgcDecided
              ? pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').toList()
              : <ExaminerNominee>[];
          final firstEndorsed = endorsedFromPool.firstOrNull;
          final secondEndorsed = endorsedFromPool.length > 1 ? endorsedFromPool[1] : null;

          final n1 = internalNominee ?? (nominees.isNotEmpty ? nominees[0] : null);
          ExaminerNominee? n2 = firstEndorsed;
          if (n2 == null) {
            if (isPhd && pool.isNotEmpty) {
              n2 = pool.first;
            } else if (externalNominees.isNotEmpty) {
              n2 = externalNominees.first;
            } else if (nominees.length > 1) {
              n2 = nominees[1];
            }
          }

          ExaminerNominee? n3 = secondEndorsed;
          if (n3 == null && !isTwoExaminers) {
            if (pool.length > 1) {
              n3 = pool[1];
            } else if (externalNominees.length > 1) {
              n3 = externalNominees[1];
            } else if (nominees.length > 2) {
              n3 = nominees[2];
            }
          }

          return pw.TableRow(
            children: [
              _buildTdCell('$idx', align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.candidateName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8)),
                    pw.Text(c.candidateId, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                    pw.Text('INTAKE: ${c.intake}', style: const pw.TextStyle(fontSize: 7)),
                    if (c.isRepeatExam)
                      pw.Text('(${c.repeatExamIndicator})', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: PdfColors.red900)),
                  ],
                ),
              ),
              _buildTdCell(c.programmeShortForm, align: pw.TextAlign.center, isBold: true),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.paper.activeTitle, style: const pw.TextStyle(fontSize: 7.5, lineSpacing: 1.2)),
                    pw.SizedBox(height: 2),
                    pw.Text('Word Count: ${c.paper.wordCount}', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (sups.isNotEmpty)
                      pw.Text('${sups.first.name}, OUM', style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold))
                    else
                      pw.Text('Penyelia OUM', style: const pw.TextStyle(fontSize: 7.5)),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: isPd
                    ? ((n1 != null && n1.nominationStatus == 'DIPERAKUKAN PGC')
                        ? _buildPdfExaminerLine(n1)
                        : pw.Text('— (Belum Dilantik — Semasa Deliberasi PGC)',
                            style: const pw.TextStyle(fontSize: 7, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700)))
                    : (n1 != null ? _buildPdfExaminerLine(n1) : pw.Text('-', style: const pw.TextStyle(fontSize: 7.5))),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: isPd
                    ? (firstEndorsed != null
                        ? _buildPdfExaminerLine(firstEndorsed)
                        : (isPhd
                            ? (pool.isNotEmpty
                                ? _buildPdfExaminerLine(pool.first)
                                : pw.Text('— (Belum Dilantik — Semasa Deliberasi PGC)',
                                    style: const pw.TextStyle(fontSize: 7, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700)))
                            : (pool.isNotEmpty
                                ? pw.Column(
                                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                                    children: [
                                      for (final pNom in pool) ...[
                                        _buildPdfExaminerLine(pNom),
                                        if (pNom != pool.last)
                                          pw.Container(
                                            margin: const pw.EdgeInsets.symmetric(vertical: 2),
                                            height: 0.5,
                                            color: PdfColors.grey400,
                                          ),
                                      ],
                                    ],
                                  )
                                : pw.Text('-', style: const pw.TextStyle(fontSize: 7.5)))))
                    : (n2 != null ? _buildPdfExaminerLine(n2) : pw.Text('-', style: const pw.TextStyle(fontSize: 7.5))),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: isPd
                    ? (isTwoExaminers
                        ? pw.Text('TIDAK BERKAITAN', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))
                        : (secondEndorsed != null
                            ? _buildPdfExaminerLine(secondEndorsed)
                            : (isPhd
                                ? (pool.length > 1
                                    ? pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          for (final pNom in pool.skip(1)) ...[
                                            _buildPdfExaminerLine(pNom),
                                            if (pNom != pool.last)
                                              pw.Container(
                                                margin: const pw.EdgeInsets.symmetric(vertical: 2),
                                                height: 0.5,
                                                color: PdfColors.grey400,
                                              ),
                                          ],
                                        ],
                                      )
                                    : pw.Text('— (Belum Dilantik — Semasa Deliberasi PGC)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)))
                                : pw.Text('TIDAK BERKAITAN', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)))))
                    : (isTwoExaminers
                        ? pw.Text('TIDAK BERKAITAN', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600))
                        : (n3 != null
                            ? _buildPdfExaminerLine(n3)
                            : pw.Text('— (Belum Dilantik — Semasa Deliberasi PGC)', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)))),
              ),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _buildPdfSupervisorLine(AcademicSupervisor sup, String tag) {
    final instDisplay = sup.affiliation == 'Internal OUM' ? 'OUM' : sup.institutionName;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (tag.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 1.5),
            child: pw.Text(
              tag.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 6.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
          ),
        if (sup.isExternal && sup.cvUrl.isNotEmpty)
          pw.UrlLink(
            destination: sup.cvUrl,
            child: pw.Text(
              '${sup.name}, $instDisplay',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
                decoration: pw.TextDecoration.underline,
              ),
            ),
          )
        else
          pw.Text(
            '${sup.name}, $instDisplay',
            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
          ),
        if (sup.expertise.isNotEmpty)
          pw.Text('(Bidang: ${sup.expertise})', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
      ],
    );
  }

  static pw.Widget _buildPdfExaminerLine(ExaminerNominee ex) {
    if (ex.isNotApplicable) {
      return pw.Text('TIDAK BERKAITAN', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600));
    }

    final inst = ex.institution.contains('Open University Malaysia') ? 'OUM' : ex.institution;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (ex.isExternal && ex.cvUrl.isNotEmpty)
          pw.UrlLink(
            destination: ex.cvUrl,
            child: pw.Text(
              '${ex.name}, $inst',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
                decoration: pw.TextDecoration.underline,
              ),
            ),
          )
        else
          pw.Text(
            '${ex.name}, $inst',
            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
          ),
        if (ex.expertise.isNotEmpty)
          pw.Text('(Bidang: ${ex.expertise})', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
      ],
    );
  }

  static pw.Widget _buildThCell(String text, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
      ),
    );
  }

  static pw.Widget _buildTdCell(String text, {pw.TextAlign align = pw.TextAlign.left, bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal, color: PdfColors.black),
      ),
    );
  }
}
