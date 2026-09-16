import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/models/master_committee_paper.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/master_paper_preview_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/master_paper_table_templates.dart';
import 'package:orbit_platform/shared/services/master_paper_exporter.dart';
import 'package:orbit_platform/shared/services/master_paper_pdf_builder.dart';

void main() {
  group('ORB-UI-M03 Revision 04A — Official MJPAU Paper Fidelity & Mixed Orientation Tests', () {
    test('1-6. Exact Official MJPAU Paper Mail-Merge Template Structure & Locked Wording', () {
      final viewModel = GovernanceViewModel();
      final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);

      expect(pgcPaper.facultyName, equals('Faculty of Education (FoE)'));
      expect(pgcPaper.paperReference, equals('KERTAS PGC FoE BIL. 09/2026'));
      expect(pgcPaper.category, equals(MasterPaperCategory.keputusan));

      // Header expansion
      expect(pgcPaper.headerMjpauText, contains('BIL. 09/2026'));
      expect(pgcPaper.headerMjpauText, contains('MESYUARAT JAWATANKUASA PENGURUSAN AKADEMIK UNIVERSITI'));

      // Title must reflect dual programmes
      expect(pgcPaper.paperTitle, contains('PELANTIKAN PENYELIA, PENILAI DAN PEMERIKSA BAGI PELAJAR PROGRAM'));
      expect(pgcPaper.paperTitle, contains('DOCTOR OF EDUCATION'));
      expect(pgcPaper.paperTitle, contains('DOCTOR OF PHILOSOPHY (EDUCATION)'));

      // 1.0 Objektif (Exact Mail-Merge locked text)
      expect(
        pgcPaper.objective,
        equals(
          'Kertas ini bertujuan untuk mendapatkan pengesahan dari ahli-ahli mesyuarat berhubung pelantikan penyelia, penilai dan pemeriksa bagi program Doctor of Education dan Doctor of Philosophy (Education).',
        ),
      );

      // 2.0 Kandungan (Exact Mail-Merge locked text)
      expect(
        pgcPaper.background,
        contains(
          'Mesyuarat Jawatankuasa Akademik Pascasiswazah yang telah diadakan pada 28 September 2026 telah meneliti dan memperakukan pelantikan penyelia, penilai dan pemeriksa bagi pelajar Doctor of Education dan Doctor of Philosophy (Education) seperti senarai pada Lampiran 1.',
        ),
      );

      // 3.0 Penutup (Exact Mail-Merge locked text)
      expect(
        pgcPaper.conclusion,
        equals(
          'Sehubungan dengan itu, pengesahan MJPAU adalah diperlukan untuk pelantikan penyelia, penilai dan pemeriksa bagi program Doctor of Education dan Doctor of Philosophy (Education) seperti senarai pada Lampiran 1.',
        ),
      );

      // Running footer format
      expect(pgcPaper.runningFooterText, equals('Mesyuarat Jawatankuasa Pengurusan Akademik Universiti Bil. 09/2026 (15 Oktober 2026)'));

      // Meeting venue
      expect(pgcPaper.meetingVenue, equals('Google Meet'));
    });

    test('7-11. Numbered Attendance & Automated Member Roles Verification', () {
      final viewModel = GovernanceViewModel();
      final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);

      // Present members
      expect(pgcPaper.presentMembers, isNotEmpty);
      final chair = pgcPaper.presentMembers.first;
      expect(chair.name, contains('Prof. Dr. Ahmad Zakaria'));
      expect(chair.role, equals('Pengerusi'));

      // Absent members
      expect(pgcPaper.absentMembers, isNotEmpty);
      final absent = pgcPaper.absentMembers.first;
      expect(absent.name, contains('Prof. Madya Dr. Zulkifli'));
      expect(absent.role, contains('Cuti Sabatikal Perubatan'));

      // Secretariat members
      expect(pgcPaper.secretariatMembers, isNotEmpty);
      expect(pgcPaper.secretariatMembers.any((m) => m.role.contains('OUM Graduate Centre')), isTrue);
    });

    test('12-16. Dual Programmes, Short Forms, and Prototype Data Coverage', () {
      final viewModel = GovernanceViewModel();
      final pgcCases = viewModel.currentPgcCycleCases;

      expect(pgcCases.length, equals(10));
      for (final c in pgcCases) {
        expect(c.faculty, equals('Faculty of Education (FoE)'));
        expect(['Doctor of Education', 'Doctor of Philosophy (Education)'].contains(c.programme), isTrue);
        expect(['EDD', 'PHD (EDU)'].contains(c.programmeShortForm), isTrue);
        expect(c.intake, isNotEmpty);
      }

      // Check specific data points
      final pgr02Case = pgcCases.firstWhere((c) => c.applicationType == 'PGR02');
      expect(pgr02Case.paper.previousResearchTitle, isNotEmpty);
      expect(pgr02Case.paper.activeTitle, isNotEmpty);
      expect(pgr02Case.previousSupervisor, isNotEmpty);

      final repeatCase = pgcCases.firstWhere((c) => c.isRepeatExam);
      expect(repeatCase.repeatExamIndicator, isNotEmpty);

      final notApplicableNomineeCase = pgcCases.firstWhere((c) => c.paper.examinerNominees.any((n) => n.isNotApplicable));
      expect(notApplicableNomineeCase.paper.examinerNominees.any((n) => n.isNotApplicable), isTrue);
    });

    testWidgets('17-21. MasterPaperTableTemplates renders clean columns, programme short forms, and Bentang button', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final viewModel = GovernanceViewModel();
      final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);

      final secSup = pgcPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenyelia);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(section: secSup),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BIL'), findsOneWidget);
      expect(find.text('NAMA PELAJAR / INTAKE'), findsOneWidget);
      expect(find.text('PROGRAM'), findsOneWidget);
      expect(find.text('TAJUK KAJIAN'), findsOneWidget);
      expect(find.text('PENYELIA UTAMA & BERSAMA'), findsOneWidget);
      expect(find.text('Bentang'), findsWidgets);
      expect(find.textContaining('EDD'), findsWidgets);
    });

    testWidgets('22-25. MasterPaperPreviewModal renders locked formal paper without summary table or sign-off block', (tester) async {
      tester.view.physicalSize = const Size(1400, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final viewModel = GovernanceViewModel();
      final paper = viewModel.getMasterPaper(CommitteeType.pgc);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  MasterPaperPreviewModal.show(
                    context,
                    paper: paper,
                    viewModel: viewModel,
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      // Official MJPAU Header & Sections
      expect(find.textContaining('MESYUARAT JAWATANKUASA PENGURUSAN AKADEMIK UNIVERSITI (BIL. 09/2026)'), findsOneWidget);
      expect(find.text('1.0 OBJEKTIF'), findsOneWidget);
      expect(find.text('2.0 KANDUNGAN'), findsOneWidget);
      expect(find.text('3.0 PENUTUP'), findsOneWidget);

      // Ensure NO invented summary table headings
      expect(find.text('2.2 Ringkasan Permohonan Mengikut Kategori & Lampiran'), findsNothing);
      expect(find.text('JUMLAH KESELURUHAN KES (TOTAL CASES):'), findsNothing);

      // Functional buttons
      expect(find.text('Download DOCX'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
    });

    test('26-28. MasterPaperExporter generates DOCX with Section1 Portrait & Section2 Landscape and Word Zoom settings', () {
      final viewModel = GovernanceViewModel();
      final paper = viewModel.getMasterPaper(CommitteeType.pgc);

      // DOCX export (isPrintMode: false)
      final docxHtml = MasterPaperExporter.generateDocumentHtmlForTest(paper, isPrintMode: false);
      expect(docxHtml, contains('<w:View>Print</w:View>'));
      expect(docxHtml, contains('<w:Zoom>100</w:Zoom>'));
      expect(docxHtml, contains('@page Section1 { size: 595.3pt 841.9pt;'));
      expect(docxHtml, contains('@page Section2 { size: 841.9pt 595.3pt;'));
      expect(docxHtml, contains('div.Section1 { page: Section1; }'));
      expect(docxHtml, contains('div.Section2 { page: Section2; mso-break-type: section-break; }'));
      expect(docxHtml, contains('LAMPIRAN 1'));
      expect(docxHtml, contains('href="https://orbit.oum.edu.my/evidence/cv/'));
      expect(docxHtml, isNot(contains('orbit-print-now-btn')));
      expect(docxHtml, isNot(contains('<script>')));

      // Print mode (isPrintMode: true)
      final printHtml = MasterPaperExporter.generateDocumentHtmlForTest(paper, isPrintMode: true);
      expect(printHtml, contains('orbit-print-now-btn'));
      expect(printHtml, contains('window.print()'));
    });

    test('29-30. MasterPaperPdfBuilder generates binary PDF with Mixed Orientation and genuine PDF trailer', () async {
      final viewModel = GovernanceViewModel();
      final paper = viewModel.getMasterPaper(CommitteeType.pgc);

      final pdfBytes = await MasterPaperPdfBuilder.buildPdfBytes(paper);
      expect(pdfBytes, isNotEmpty);

      // Magic bytes (%PDF-)
      final header = String.fromCharCodes(pdfBytes.sublist(0, 5));
      expect(header, equals('%PDF-'));

      // Trailer (%%EOF)
      final trailer = String.fromCharCodes(pdfBytes.sublist(pdfBytes.length - 6));
      expect(trailer, contains('%%EOF'));
    });
  });
}
