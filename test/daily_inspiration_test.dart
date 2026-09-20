import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/daily_inspiration_models.dart';
import 'package:orbit_platform/features/candidate/services/daily_inspiration_service.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/daily_inspiration_card.dart';
import 'package:orbit_platform/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApplicationsViewModel viewModel;

  setUp(() {
    viewModel = ApplicationsViewModel();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
  });

  group('ORBIT V1 — DAILY INSPIRATION UNIT & DETERMINISTIC SERVICE TESTS', () {
    test('1. Stage resolution maps candidate stages correctly', () {
      expect(
        DailyInspirationService.resolveStage('Supervisor Nomination / Pre-Research Stage'),
        DailyInspirationStage.preResearch,
      );
      expect(
        DailyInspirationService.resolveStage('Proposal Stage'),
        DailyInspirationStage.proposal,
      );
      expect(
        DailyInspirationService.resolveStage('Proposal Development Stage'),
        DailyInspirationStage.proposal,
      );
      expect(
        DailyInspirationService.resolveStage('Post-Proposal Defence Correction'),
        DailyInspirationStage.postProposalCorrection,
      );
      expect(
        DailyInspirationService.resolveStage('Thesis / Viva Stage'),
        DailyInspirationStage.thesisDevelopment,
      );
      expect(
        DailyInspirationService.resolveStage('Viva Preparation Stage'),
        DailyInspirationStage.vivaPreparation,
      );
      expect(
        DailyInspirationService.resolveStage('Post-Viva Correction Stage'),
        DailyInspirationStage.postVivaCorrection,
      );
      expect(
        DailyInspirationService.resolveStage('Unknown Stage'),
        DailyInspirationStage.general,
      );
    });

    test('2. Same candidate + same date yields exact identical quotation and author across calls', () {
      final date = DateTime(2026, 9, 20);
      final quote1 = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: date,
      );
      final quote2 = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: date,
      );

      expect(quote1, equals(quote2));
      expect(quote1.text, isNotEmpty);
      expect(quote1.author, isNotEmpty);
      expect(
        DailyInspirationLibrary.stageThemeMapping[DailyInspirationStage.proposal],
        contains(quote1.theme),
      );
    });

    test('3. Different candidates on the same date receive candidate-specific stage-appropriate quotations', () {
      final date = DateTime(2026, 9, 20);

      final ahmadQuote = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: date,
      );

      final aisyahQuote = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2024-9102',
        stage: 'Supervisor Nomination / Pre-Research Stage',
        date: date,
      );

      expect(ahmadQuote.text, isNotEmpty);
      expect(aisyahQuote.text, isNotEmpty);
      expect(
        DailyInspirationLibrary.stageThemeMapping[DailyInspirationStage.proposal],
        contains(ahmadQuote.theme),
      );
      expect(
        DailyInspirationLibrary.stageThemeMapping[DailyInspirationStage.preResearch],
        contains(aisyahQuote.theme),
      );
      expect(ahmadQuote.text, isNot(equals(aisyahQuote.text)));
    });

    test('4. Same candidate on consecutive dates rotates quotations deterministically', () {
      final day1 = DateTime(2026, 9, 20);
      final day2 = DateTime(2026, 9, 21);

      final quoteDay1 = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: day1,
      );

      final quoteDay2 = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: day2,
      );

      expect(quoteDay1.text, isNot(equals(quoteDay2.text)));
    });

    test('5. Curated quotation library contains >80 verified quotations with non-empty text and author', () {
      expect(DailyInspirationLibrary.allQuotes.length, greaterThanOrEqualTo(80));

      final ids = <String>{};
      for (final quote in DailyInspirationLibrary.allQuotes) {
        expect(quote.id, isNotEmpty);
        expect(ids.add(quote.id), isTrue, reason: 'Duplicate quote ID: ${quote.id}');
        expect(quote.text.trim(), isNotEmpty);
        expect(quote.author.trim(), isNotEmpty);
      }
    });

    test('6. Stage theme eligibility maps to robust quotation sub-pools', () {
      for (final stage in DailyInspirationStage.values) {
        final quotes = DailyInspirationLibrary.quotesForStage(stage);
        expect(quotes.length, greaterThanOrEqualTo(10));
        for (final q in quotes) {
          expect(q.text.trim(), isNotEmpty);
          expect(q.author.trim(), isNotEmpty);
        }
      }
    });

    test('7. Date formatting produces professional calendar string', () {
      final formatted = DailyInspirationService.formatCardDate(DateTime(2026, 9, 20));
      expect(formatted, '20 September 2026');
    });
  });

  group('ORBIT V1 — DAILY INSPIRATION WIDGET & CANDIDATE HOME UAT TESTS', () {
    testWidgets('8. DailyInspirationCard renders title, quotation, author attribution, and formatted date',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      final testDate = DateTime(2026, 9, 20);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DailyInspirationCard(
              candidateId: 'CGS-2023-8819',
              candidateStage: 'Proposal Stage',
              date: testDate,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.text('20 September 2026'), findsOneWidget);

      final expectedQuote = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: testDate,
      );
      expect(find.text('“${expectedQuote.text}”'), findsOneWidget);
      expect(find.text('— ${expectedQuote.author}'), findsOneWidget);
    });

    testWidgets(
        '9. Candidate Home renders enlarged Daily Inspiration card with matching top and bottom edge alignment in wide layout',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: viewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.byType(DailyInspirationCard), findsOneWidget);

      // Verify existing Candidate Home key actions remain present
      expect(find.text('MY NEXT ACTION'), findsOneWidget);
      expect(find.textContaining('Proposal Defence'), findsWidgets);
      expect(find.text('CURRENT APPROVED RESEARCH TITLE'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify actual visible card rectangles match on top, bottom, and height within 1.0px tolerance
      final summaryFinder = find.byKey(const Key('candidate-summary-card'));
      final inspirationFinder = find.byKey(const Key('daily-inspiration-card'));

      expect(summaryFinder, findsOneWidget);
      expect(inspirationFinder, findsOneWidget);

      final summaryRect = tester.getRect(summaryFinder);
      final inspirationRect = tester.getRect(inspirationFinder);

      expect((summaryRect.top - inspirationRect.top).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRect.bottom - inspirationRect.bottom).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRect.height - inspirationRect.height).abs(), lessThanOrEqualTo(1.0));
    });

    testWidgets('10. Candidate Home renders Daily Inspiration in narrow mobile/tablet layout without overflow',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(850, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: viewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.byType(DailyInspirationCard), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify stacked layout positioning
      final summaryFinder = find.byKey(const Key('candidate-summary-card'));
      final inspirationFinder = find.byKey(const Key('daily-inspiration-card'));

      final summaryRect = tester.getRect(summaryFinder);
      final inspirationRect = tester.getRect(inspirationFinder);

      expect(inspirationRect.top, greaterThanOrEqualTo(summaryRect.bottom));

      // Verify DailyInspirationCard itself renders without overflow even at narrow 300px width
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: DailyInspirationCard(
                candidateId: 'CGS-2023-8819',
                candidateStage: 'Proposal Stage',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        '11. Persona switch Ahmad <-> Nur Aisyah dynamically updates and restores Daily Inspiration quotation and maintains aligned layout',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      final ahmadExpected = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2023-8819',
        stage: 'Proposal Stage',
        date: DateTime.now(),
      );

      final aisyahExpected = DailyInspirationService.getInspiration(
        candidateId: 'CGS-2024-9102',
        stage: 'Supervisor Nomination / Pre-Research Stage',
        date: DateTime.now(),
      );

      // Verify initial Ahmad Daily Inspiration quote and author
      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.text('“${ahmadExpected.text}”'), findsOneWidget);
      expect(find.text('— ${ahmadExpected.author}'), findsOneWidget);

      // Verify Ahmad's visible card geometry
      final summaryFinderAhmad = find.byKey(const Key('candidate-summary-card'));
      final inspirationFinderAhmad = find.byKey(const Key('daily-inspiration-card'));

      expect(summaryFinderAhmad, findsOneWidget);
      expect(inspirationFinderAhmad, findsOneWidget);

      final summaryRectAhmad = tester.getRect(summaryFinderAhmad);
      final inspirationRectAhmad = tester.getRect(inspirationFinderAhmad);

      expect((summaryRectAhmad.top - inspirationRectAhmad.top).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRectAhmad.bottom - inspirationRectAhmad.bottom).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRectAhmad.height - inspirationRectAhmad.height).abs(), lessThanOrEqualTo(1.0));

      // Switch persona to Nur Aisyah
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;
      await tester.pumpAndSettle();

      // Verify Nur Aisyah received her distinct pre-research inspiration quotation & author
      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.text('“${aisyahExpected.text}”'), findsOneWidget);
      expect(find.text('— ${aisyahExpected.author}'), findsOneWidget);
      expect(find.text('“${ahmadExpected.text}”'), findsNothing);

      // Verify Nur Aisyah's visible card geometry is also equal height and aligned
      final summaryFinderAisyah = find.byKey(const Key('candidate-summary-card'));
      final inspirationFinderAisyah = find.byKey(const Key('daily-inspiration-card'));

      expect(summaryFinderAisyah, findsOneWidget);
      expect(inspirationFinderAisyah, findsOneWidget);

      final summaryRectAisyah = tester.getRect(summaryFinderAisyah);
      final inspirationRectAisyah = tester.getRect(inspirationFinderAisyah);

      expect((summaryRectAisyah.top - inspirationRectAisyah.top).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRectAisyah.bottom - inspirationRectAisyah.bottom).abs(), lessThanOrEqualTo(1.0));
      expect((summaryRectAisyah.height - inspirationRectAisyah.height).abs(), lessThanOrEqualTo(1.0));

      // Switch back to Ahmad
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
      await tester.pumpAndSettle();

      // Verify Ahmad's original same-day inspiration quotation & author are restored
      expect(find.text('DAILY INSPIRATION'), findsOneWidget);
      expect(find.text('“${ahmadExpected.text}”'), findsOneWidget);
      expect(find.text('— ${ahmadExpected.author}'), findsOneWidget);
      expect(find.text('“${aisyahExpected.text}”'), findsNothing);
    });
  });
}
