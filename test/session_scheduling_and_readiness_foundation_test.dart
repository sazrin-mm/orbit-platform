import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';

void main() {
  group('CORRECTION 08N-F — Phase 2A-R Session Scheduling & Readiness Foundation Tests', () {
    // ------------------------------------------------------------------------
    // 1. Normal PhD Panel Composition
    // ------------------------------------------------------------------------
    test('1. Normal PhD requires 1 Internal + 2 External + Chairperson separately', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.phd,
        isStaffCandidate: false,
      );

      expect(comp.awardTier, equals(DoctoralAwardTier.phd));
      expect(comp.isStaffCandidate, isFalse);
      expect(comp.requiredInternalCount, equals(1));
      expect(comp.requiredExternalCount, equals(2));
      expect(comp.totalAssessorsOrExaminers, equals(3));
      expect(comp.requiresChairperson, isTrue);
      expect(comp.summaryLabel, contains('1 Internal, 2 External'));
    });

    // ------------------------------------------------------------------------
    // 2. Normal DBA / EdD / DN Panel Composition
    // ------------------------------------------------------------------------
    test('2. Normal DBA/EdD/DN requires 1 Internal + 1 External + Chairperson separately', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: false,
      );

      expect(comp.awardTier, equals(DoctoralAwardTier.professionalDoc));
      expect(comp.isStaffCandidate, isFalse);
      expect(comp.requiredInternalCount, equals(1));
      expect(comp.requiredExternalCount, equals(1));
      expect(comp.totalAssessorsOrExaminers, equals(2));
      expect(comp.requiresChairperson, isTrue);
      expect(comp.summaryLabel, contains('1 Internal, 1 External'));
    });

    // ------------------------------------------------------------------------
    // 3. PhD Staff Candidate Override
    // ------------------------------------------------------------------------
    test('3. PhD OUM Staff Candidate requires 0 Internal + 3 External + Chairperson separately', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.phd,
        isStaffCandidate: true,
      );

      expect(comp.awardTier, equals(DoctoralAwardTier.phd));
      expect(comp.isStaffCandidate, isTrue);
      expect(comp.requiredInternalCount, equals(0));
      expect(comp.requiredExternalCount, equals(3));
      expect(comp.totalAssessorsOrExaminers, equals(3));
      expect(comp.requiresChairperson, isTrue);
      expect(comp.summaryLabel, contains('0 Internal, 3 External'));
      expect(comp.summaryLabel, contains('OUM Staff Candidate Override'));
    });

    // ------------------------------------------------------------------------
    // 4. DBA / EdD / DN Staff Candidate Override
    // ------------------------------------------------------------------------
    test('4. DBA/EdD/DN OUM Staff Candidate requires 0 Internal + 2 External + Chairperson separately', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: true,
      );

      expect(comp.awardTier, equals(DoctoralAwardTier.professionalDoc));
      expect(comp.isStaffCandidate, isTrue);
      expect(comp.requiredInternalCount, equals(0));
      expect(comp.requiredExternalCount, equals(2));
      expect(comp.totalAssessorsOrExaminers, equals(2));
      expect(comp.requiresChairperson, isTrue);
      expect(comp.summaryLabel, contains('0 Internal, 2 External'));
      expect(comp.summaryLabel, contains('OUM Staff Candidate Override'));
    });

    // ------------------------------------------------------------------------
    // 5. Unknown Programme: MUST NOT Silently Default to Professional Doctorate
    // ------------------------------------------------------------------------
    test('5. Unknown programme throws UnsupportedDoctoralProgrammeException and does NOT default', () {
      const unknownProg = 'Doctor of Galactic Space Exploration';
      const unknownCode = 'DGSE-999';

      final resolvedNull = DoctoralProgrammeRegistry.resolveAwardTier(
        programme: unknownProg,
        programmeCode: unknownCode,
      );
      expect(resolvedNull, isNull, reason: 'Must return null for unknown programme without guessing');

      expect(
        () => DoctoralProgrammeRegistry.resolveAwardTierOrThrow(
          programme: unknownProg,
          programmeCode: unknownCode,
        ),
        throwsA(isA<UnsupportedDoctoralProgrammeException>()),
      );

      // Verify known programmes resolve accurately
      expect(
        DoctoralProgrammeRegistry.resolveAwardTier(programme: 'Doctor of Philosophy (Education)'),
        equals(DoctoralAwardTier.phd),
      );
      expect(
        DoctoralProgrammeRegistry.resolveAwardTier(programmeCode: 'PHD-IT'),
        equals(DoctoralAwardTier.phd),
      );
      expect(
        DoctoralProgrammeRegistry.resolveAwardTier(programme: 'Doctor of Education'),
        equals(DoctoralAwardTier.professionalDoc),
      );
      expect(
        DoctoralProgrammeRegistry.resolveAwardTier(programmeShortForm: 'DBA'),
        equals(DoctoralAwardTier.professionalDoc),
      );
      expect(
        DoctoralProgrammeRegistry.resolveAwardTier(programme: 'Doctor of Nursing'),
        equals(DoctoralAwardTier.professionalDoc),
      );
    });

    // ------------------------------------------------------------------------
    // 6. SESSION DATE ESTABLISHED Milestone: Succeeds Without Chairperson
    // ------------------------------------------------------------------------
    test('6. SESSION DATE ESTABLISHED succeeds without Chairperson', () {
      const sched = SessionSchedulingState(
        id: 'SCHED-TEST-001',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: false, // NOT confirmed
        chairpersonNomineeId: null, // NOT yet assigned
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-001',
            displayName: 'Assoc. Prof. Dr. Internal A',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Available',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'Prof. Dr. External B',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
        clashRecords: [],
      );

      expect(sched.areRequiredAssessorsAvailable, isTrue);
      expect(sched.hasHardConflicts, isFalse);
      expect(sched.isSessionDateEstablished, isTrue, reason: 'Chairperson confirmation is NOT required for date establishment');
    });

    // ------------------------------------------------------------------------
    // 7. Appointment Release Readiness: Succeeds Without Chairperson
    // ------------------------------------------------------------------------
    test('7. Appointment Release Readiness succeeds without Chairperson', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: false,
      );

      const sched = SessionSchedulingState(
        id: 'SCHED-TEST-002',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: false, // NOT confirmed
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-001',
            displayName: 'Assoc. Prof. Dr. Internal A',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'Prof. Dr. External B',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      final readiness = AppointmentReleaseReadiness.evaluate(sched, composition: comp);

      expect(readiness.sessionDateEstablished, isTrue);
      expect(readiness.assessorsAvailable, isTrue);
      expect(readiness.noHardConflicts, isTrue);
      expect(readiness.isReady, isTrue, reason: 'Chairperson must NOT block Appointment Release Readiness');
      expect(readiness.summary, contains('APPOINTMENT RELEASE READY'));
    });

    // ------------------------------------------------------------------------
    // 8. Final Session Readiness: Strictly Requires Chairperson Confirmation
    // ------------------------------------------------------------------------
    test('8. Final Session Readiness requires Chairperson confirmation', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: false,
      );

      // A. Without Chairperson Confirmation
      const schedWithoutChair = SessionSchedulingState(
        id: 'SCHED-TEST-003',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: false, // BLOCKED
        actualDispatchDate: '2026-10-01',
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-001',
            displayName: 'Assoc. Prof. Dr. Internal A',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'Prof. Dr. External B',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      final finalReadinessBlocked = FinalSessionReadiness.evaluate(
        schedWithoutChair,
        composition: comp,
        actualDispatchDate: DateTime(2026, 10, 1),
      );

      expect(finalReadinessBlocked.isReady, isFalse);
      expect(finalReadinessBlocked.chairpersonConfirmed, isFalse);
      expect(finalReadinessBlocked.missingGates, contains('Chairperson confirmation required for final session readiness'));
      expect(finalReadinessBlocked.summary, contains('FINAL SESSION NOT READY'));

      // B. With Chairperson Confirmed
      final schedWithChair = schedWithoutChair.copyWith(
        chairpersonConfirmed: true,
        chairpersonNomineeId: 'NOM-CHAIR-001',
        chairpersonName: 'Prof. Dr. Chairperson Z',
      );

      final finalReadinessReady = FinalSessionReadiness.evaluate(
        schedWithChair,
        composition: comp,
        actualDispatchDate: DateTime(2026, 10, 1),
      );

      expect(finalReadinessReady.isReady, isTrue);
      expect(finalReadinessReady.chairpersonConfirmed, isTrue);
      expect(finalReadinessReady.summary, contains('FINAL SESSION READY'));
    });

    // ------------------------------------------------------------------------
    // 9. Hard Conflict: Blocks Date Establishment
    // ------------------------------------------------------------------------
    test('9. Hard conflict blocks date establishment and appointment release', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: false,
      );

      const schedWithHardClash = SessionSchedulingState(
        id: 'SCHED-TEST-004',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        clashRecords: [
          SchedulingClashRecord(
            id: 'CLASH-001',
            severity: ClashSeverity.hardConflict,
            participantId: 'NOM-INT-001',
            participantName: 'Assoc. Prof. Dr. Internal A',
            reason: 'Assessor overlapping another Viva session at 10:00 AM on 15 Nov 2026',
            conflictingSessionRef: 'ORB-2026-FBM-0099',
            isResolved: false,
          ),
        ],
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-001',
            displayName: 'Assoc. Prof. Dr. Internal A',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'Prof. Dr. External B',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      expect(schedWithHardClash.hasHardConflicts, isTrue);
      expect(schedWithHardClash.isSessionDateEstablished, isFalse, reason: 'Hard clash must block session date establishment');

      final readiness = AppointmentReleaseReadiness.evaluate(schedWithHardClash, composition: comp);
      expect(readiness.isReady, isFalse);
      expect(readiness.noHardConflicts, isFalse);
      expect(readiness.missingGates, contains('Unresolved hard scheduling conflict detected'));
    });

    // ------------------------------------------------------------------------
    // 10. Warning: Does NOT Block Date Establishment
    // ------------------------------------------------------------------------
    test('10. Warning advisory does not block date establishment or appointment release', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.professionalDoc,
        isStaffCandidate: false,
      );

      const schedWithWarning = SessionSchedulingState(
        id: 'SCHED-TEST-005',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        clashRecords: [
          SchedulingClashRecord(
            id: 'WARN-001',
            severity: ClashSeverity.warning,
            participantId: 'NOM-INT-001',
            participantName: 'Assoc. Prof. Dr. Internal A',
            reason: 'Assessor has a faculty committee meeting scheduled on same afternoon at 3:00 PM',
            isResolved: false,
          ),
        ],
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-001',
            displayName: 'Assoc. Prof. Dr. Internal A',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'Prof. Dr. External B',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      expect(schedWithWarning.hasHardConflicts, isFalse);
      expect(schedWithWarning.hasWarnings, isTrue);
      expect(schedWithWarning.isSessionDateEstablished, isTrue, reason: 'Warning must not block session date establishment');

      final readiness = AppointmentReleaseReadiness.evaluate(schedWithWarning, composition: comp);
      expect(readiness.isReady, isTrue, reason: 'Warning must not block appointment release');
    });

    // ------------------------------------------------------------------------
    // 11. Calendar-Month Calculations: Month-End Clamping and Year Transitions
    // ------------------------------------------------------------------------
    test('11. Calendar-month arithmetic with month-end clamping and leap years', () {
      // Standard 15 Jan -> 15 Feb
      final jan15 = DateTime(2026, 1, 15);
      final feb15 = CalendarMonthHelper.addOneCalendarMonth(jan15);
      expect(feb15.year, equals(2026));
      expect(feb15.month, equals(2));
      expect(feb15.day, equals(15));

      // Month-end clamping: Jan 31 -> Feb 28 (non-leap year 2026)
      final jan31 = DateTime(2026, 1, 31);
      final feb28 = CalendarMonthHelper.addOneCalendarMonth(jan31);
      expect(feb28.year, equals(2026));
      expect(feb28.month, equals(2));
      expect(feb28.day, equals(28));

      // Month-end clamping in leap year: Jan 31 2028 -> Feb 29 2028
      final jan31Leap = DateTime(2028, 1, 31);
      final feb29Leap = CalendarMonthHelper.addOneCalendarMonth(jan31Leap);
      expect(feb29Leap.year, equals(2028));
      expect(feb29Leap.month, equals(2));
      expect(feb29Leap.day, equals(29));

      // Month-end clamping: Mar 31 -> Apr 30
      final mar31 = DateTime(2026, 3, 31);
      final apr30 = CalendarMonthHelper.addOneCalendarMonth(mar31);
      expect(apr30.year, equals(2026));
      expect(apr30.month, equals(4));
      expect(apr30.day, equals(30));

      // Year transition: Dec 15 -> Jan 15 (next year)
      final dec15 = DateTime(2026, 12, 15);
      final jan15Next = CalendarMonthHelper.addOneCalendarMonth(dec15);
      expect(jan15Next.year, equals(2027));
      expect(jan15Next.month, equals(1));
      expect(jan15Next.day, equals(15));

      // Year transition month-end: Dec 31 -> Jan 31 (next year)
      final dec31 = DateTime(2026, 12, 31);
      final jan31Next = CalendarMonthHelper.addOneCalendarMonth(dec31);
      expect(jan31Next.year, equals(2027));
      expect(jan31Next.month, equals(1));
      expect(jan31Next.day, equals(31));
    });

    // ------------------------------------------------------------------------
    // 12. Reading Due Date > Scheduled Session Date: Timeline Conflict
    // ------------------------------------------------------------------------
    test('12. Reading Due Date > Session Date returns TIMELINE CONFLICT', () {
      final dispatchDate = DateTime(2026, 1, 15);
      final readingDueDate = CalendarMonthHelper.addOneCalendarMonth(dispatchDate); // 15 Feb 2026
      final prematureSessionDate = DateTime(2026, 2, 10); // 5 days before reading due date

      final result = TimelineGuard.validate(
        actualDispatchDate: dispatchDate,
        scheduledSessionDate: prematureSessionDate,
      );

      expect(result.hasConflict, isTrue);
      expect(result.isValid, isFalse);
      expect(result.readingDueDate, equals(readingDueDate));
      expect(result.statusLabel, equals('TIMELINE CONFLICT / REVIEW REQUIRED'));
      expect(result.conflictMessage, contains('occurs before the mandatory 1-calendar-month reading due date'));
    });

    // ------------------------------------------------------------------------
    // 13. Reading Due Date <= Scheduled Session Date: Timeline Valid
    // ------------------------------------------------------------------------
    test('13. Reading Due Date <= Session Date returns TIMELINE VALID', () {
      final dispatchDate = DateTime(2026, 1, 15);
      final readingDueDate = CalendarMonthHelper.addOneCalendarMonth(dispatchDate); // 15 Feb 2026
      final validSessionDate = DateTime(2026, 2, 20); // 5 days after reading due date

      final result = TimelineGuard.validate(
        actualDispatchDate: dispatchDate,
        scheduledSessionDate: validSessionDate,
      );

      expect(result.hasConflict, isFalse);
      expect(result.isValid, isTrue);
      expect(result.readingDueDate, equals(readingDueDate));
      expect(result.statusLabel, equals('TIMELINE VALID'));
      expect(result.conflictMessage, isNull);

      // Exactly on due date is also valid
      final exactDateResult = TimelineGuard.validate(
        actualDispatchDate: dispatchDate,
        scheduledSessionDate: readingDueDate,
      );
      expect(exactDateResult.isValid, isTrue);
    });

    // ------------------------------------------------------------------------
    // 13A. Authoritative PGR12 Reading Period Rule: PGR12-1 (1 Month) and PGR12-2 (1 Month)
    // ------------------------------------------------------------------------
    test('13A. Pgr12ReadingPeriodRule resolves 1 mo for both PGR12-1 and PGR12-2 with month-end clamping', () {
      // 1. PGR12-1: 1 calendar month
      expect(Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-1'), equals(1));
      expect(Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-1 Proposal Defence'), equals(1));

      // Required date verification: 31 Aug 2026 -> 30 Sep 2026 (clamped)
      final pdDispatch = DateTime(2026, 8, 31);
      final pdDue = Pgr12ReadingPeriodRule.computeReadingDueDate(pdDispatch, 'PGR12-1');
      expect(pdDue.year, equals(2026));
      expect(pdDue.month, equals(9));
      expect(pdDue.day, equals(30)); // 31 Aug -> 30 Sep clamped
      expect(Pgr12ReadingPeriodRule.computeReadingDueDateString(pdDispatch, 'PGR12-1'), equals('2026-09-30'));

      // Required date verification: 15 Aug 2026 -> 15 Sep 2026
      final pdDispatch15 = DateTime(2026, 8, 15);
      expect(Pgr12ReadingPeriodRule.computeReadingDueDateString(pdDispatch15, 'PGR12-1'), equals('2026-09-15'));

      // 2. PGR12-2: 1 calendar month
      expect(Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-2'), equals(1));
      expect(Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-2 Viva Voce'), equals(1));
      expect(Pgr12ReadingPeriodRule.getReadingPeriodMonths('Viva Voce (PGR12-2)'), equals(1));

      // Required date verification: 31 Aug 2026 -> 30 Sep 2026 (clamped)
      final vivaDispatch = DateTime(2026, 8, 31);
      final vivaDue = Pgr12ReadingPeriodRule.computeReadingDueDate(vivaDispatch, 'PGR12-2');
      expect(vivaDue.year, equals(2026));
      expect(vivaDue.month, equals(9));
      expect(vivaDue.day, equals(30)); // 31 Aug -> 30 Sep clamped
      expect(Pgr12ReadingPeriodRule.computeReadingDueDateString(vivaDispatch, 'PGR12-2'), equals('2026-09-30'));

      // Required date verification: 15 Aug 2026 -> 15 Sep 2026
      final vivaDispatch15 = DateTime(2026, 8, 15);
      expect(Pgr12ReadingPeriodRule.computeReadingDueDateString(vivaDispatch15, 'PGR12-2'), equals('2026-09-15'));

      // 3. Month-End Clamping across year-end and leap years for both PGR12-1 and PGR12-2:
      // Dec 31, 2025 -> Jan 31, 2026
      final dec31 = DateTime(2025, 12, 31);
      final jan31 = Pgr12ReadingPeriodRule.computeReadingDueDate(dec31, 'PGR12-2');
      expect(jan31.year, equals(2026));
      expect(jan31.month, equals(1));
      expect(jan31.day, equals(31));

      // Jan 31, 2026 -> Feb 28, 2026 (non-leap)
      final jan31NonLeap = DateTime(2026, 1, 31);
      final feb28 = Pgr12ReadingPeriodRule.computeReadingDueDate(jan31NonLeap, 'PGR12-2');
      expect(feb28.year, equals(2026));
      expect(feb28.month, equals(2));
      expect(feb28.day, equals(28));

      // Jan 31, 2028 -> Feb 29, 2028 (leap year)
      final jan31Leap = DateTime(2028, 1, 31);
      final feb29Leap = Pgr12ReadingPeriodRule.computeReadingDueDate(jan31Leap, 'PGR12-2');
      expect(feb29Leap.year, equals(2028));
      expect(feb29Leap.month, equals(2));
      expect(feb29Leap.day, equals(29));
    });

    // ------------------------------------------------------------------------
    // 13B. TimelineGuard: PGR12-2 1-Month Reading Period Enforcement
    // ------------------------------------------------------------------------
    test('13B. TimelineGuard enforces 1-month reading period for PGR12-2 / Viva Voce', () {
      final dispatchDate = DateTime(2026, 8, 31);
      // For PGR12-2, reading due date is 30 Sep 2026
      final prematureSessionDate = DateTime(2026, 9, 15); // Only 0.5 months

      final conflictResult = TimelineGuard.validate(
        actualDispatchDate: dispatchDate,
        scheduledSessionDate: prematureSessionDate,
        applicationType: 'PGR12-2 Viva Voce',
      );

      expect(conflictResult.hasConflict, isTrue);
      expect(conflictResult.isValid, isFalse);
      expect(conflictResult.readingDueDate, equals(DateTime(2026, 9, 30)));
      expect(conflictResult.conflictMessage, contains('1-calendar-month reading due date'));

      // Valid session date on or after 1 month (e.g. 15 Oct 2026)
      final validSessionDate = DateTime(2026, 10, 15);
      final validResult = TimelineGuard.validate(
        actualDispatchDate: dispatchDate,
        scheduledSessionDate: validSessionDate,
        applicationType: 'PGR12-2 Viva Voce',
      );

      expect(validResult.hasConflict, isFalse);
      expect(validResult.isValid, isTrue);
      expect(validResult.readingDueDate, equals(DateTime(2026, 9, 30)));
      expect(validResult.statusLabel, equals('TIMELINE VALID'));
    });

    // ------------------------------------------------------------------------
    // 13C. FinalSessionReadiness: Evaluates 1-calendar-month reading rule for PGR12-2 Viva Voce
    // ------------------------------------------------------------------------
    test('13C. FinalSessionReadiness evaluates 1-calendar-month reading rule for PGR12-2', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.phd,
        isStaffCandidate: false,
      );

      // PGR12-2 with dispatch on 31 Aug 2026 and session prematurely on 15 Sep 2026
      const schedPgr12_2 = SessionSchedulingState(
        id: 'SCHED-TEST-VIVA-01',
        caseId: 'ORB-FED-0199',
        orbitCaseRef: 'ORB-2026-FED-0199',
        applicationType: 'PGR12-2 Viva Voce',
        candidateId: 'CAND-8832',
        candidateName: 'Lim Chee Seng',
        awardTier: DoctoralAwardTier.phd,
        scheduledDate: '2026-09-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: true,
        actualDispatchDate: '2026-08-31',
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-1',
            displayName: 'Internal Examiner',
            role: 'Internal Examiner',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-1',
            displayName: 'External Examiner 1',
            role: 'External Examiner 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-2',
            displayName: 'External Examiner 2',
            role: 'External Examiner 2',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      // Evaluating on premature session date (15 Sep < 30 Sep reading due date)
      final readinessPremature = FinalSessionReadiness.evaluate(schedPgr12_2, composition: comp);
      expect(readinessPremature.timelineValid, isFalse);
      expect(readinessPremature.isReady, isFalse);
      expect(readinessPremature.missingGates, contains('TIMELINE CONFLICT / REVIEW REQUIRED'));

      // Evaluating with valid session date on 15 Oct 2026 (>= 30 Sep reading due date)
      final schedValid = schedPgr12_2.copyWith(scheduledDate: '2026-10-15');
      final readinessValid = FinalSessionReadiness.evaluate(schedValid, composition: comp);
      expect(readinessValid.timelineValid, isTrue);
      expect(readinessValid.isReady, isTrue);
    });

    // ------------------------------------------------------------------------
    // 14. Historical Case Backward Compatibility
    // ------------------------------------------------------------------------
    test('14. Historical case without SessionSchedulingState is backward-compatible and not blocked', () {
      const historicalCase = GovernanceCase(
        id: 'CASE-HIST-001',
        candidateId: 'CAND-7001',
        candidateName: 'Historical Candidate A',
        programme: 'Doctor of Education',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2025-FED-0001',
        submissionDate: '10 Jan 2025',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: '100% Verified in M02',
        currentOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        team: 'Postgraduate Operations',
        managerOversight: 'Dr. Manager',
        ageDays: 300,
        readiness: 'Ready',
        paper: CommitteePaper(
          caseId: 'CASE-HIST-001',
          candidateName: 'Historical Candidate A',
          candidateId: 'CAND-7001',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1',
          paperTitle: 'Kertas Cadangan Penilai PD',
          approvedResearchTitle: 'Historical Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommends approval.',
          administrativeVerification: 'OUMGC Verified',
          governanceRemarks: 'Historical case.',
          generatedDate: '2025-01-10, 10:00 AM',
          publicationState: 'Circulated',
          version: 'V01',
          status: 'Circulated',
        ),
        // sessionScheduling is null
      );

      expect(historicalCase.sessionScheduling, isNull);
      expect(historicalCase.readiness, equals('Ready'), reason: 'Must not be retroactively marked blocked or invalid');
      expect(historicalCase.isStaffCandidate, isFalse);

      // OperationalHandoff without sessionScheduling
      const historicalHandoff = OperationalHandoff(
        id: 'HANDOFF-HIST-001',
        caseId: 'CASE-HIST-001',
        candidateName: 'Historical Candidate A',
        candidateId: 'CAND-7001',
        applicationType: 'PGR12-1',
        approvalDate: '15 Feb 2025',
        pgcCycle: 'PGC Cycle 01/2025',
        finalGovernanceStatus: 'Approved',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        operationalTeam: 'Postgraduate Operations',
        nextRequiredAction: 'Issue Appointment Letter',
        handoffDate: '16 Feb 2025',
      );

      expect(historicalHandoff.sessionScheduling, isNull);
      expect(historicalHandoff.isExecutable, isTrue);
    });

    // ------------------------------------------------------------------------
    // 15. Canonical Scheduling Serialization / Deserialization
    // ------------------------------------------------------------------------
    test('15. Canonical SessionSchedulingState round-trip JSON serialization/deserialization', () {
      const original = SessionSchedulingState(
        id: 'SCHED-ROUNDTRIP-001',
        caseId: 'ORB-FED-0158',
        orbitCaseRef: 'ORB-2026-FED-0158',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-8809',
        candidateName: 'Nurul Huda binti Mansor',
        isStaffCandidate: true,
        awardTier: DoctoralAwardTier.professionalDoc,
        scheduledDate: '2026-11-20',
        scheduledTime: '2:30 PM',
        deliveryMode: SessionDeliveryMode.hybrid,
        venueOrLink: 'https://meet.google.com/test-pd-0158',
        status: SchedulingStatus.dateEstablished,
        candidateAvailable: true,
        chairpersonNomineeId: 'NOM-CHAIR-999',
        chairpersonName: 'Prof. Dr. Chairperson',
        chairpersonConfirmed: true,
        actualDispatchDate: '2026-10-15',
        readingDueDate: '2026-11-15',
        dateEstablishedAt: '2026-10-16 09:00:00',
        dateEstablishedBy: 'Staff A',
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-001',
            displayName: 'External Assessor 1',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
            confirmedDate: '2026-11-20',
            alternativeDates: ['2026-11-21', '2026-11-22'],
            respondedAt: '2026-10-16 08:30:00',
            notes: 'Available online via Google Meet',
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-002',
            displayName: 'External Assessor 2',
            role: 'External Assessor 2',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
            confirmedDate: '2026-11-20',
          ),
        ],
        clashRecords: [
          SchedulingClashRecord(
            id: 'WARN-101',
            severity: ClashSeverity.warning,
            participantId: 'NOM-EXT-001',
            participantName: 'External Assessor 1',
            reason: 'International timezone difference (GMT+8)',
            isResolved: true,
            resolvedAt: '2026-10-16 09:00:00',
            resolvedBy: 'Staff A',
          ),
        ],
        notes: 'Session confirmed with candidate and 2 external assessors.',
      );

      final jsonMap = original.toJson();
      final restored = SessionSchedulingState.fromJson(jsonMap);

      expect(restored.id, equals(original.id));
      expect(restored.caseId, equals(original.caseId));
      expect(restored.orbitCaseRef, equals(original.orbitCaseRef));
      expect(restored.applicationType, equals(original.applicationType));
      expect(restored.candidateId, equals(original.candidateId));
      expect(restored.candidateName, equals(original.candidateName));
      expect(restored.isStaffCandidate, equals(original.isStaffCandidate));
      expect(restored.awardTier, equals(original.awardTier));
      expect(restored.scheduledDate, equals(original.scheduledDate));
      expect(restored.scheduledTime, equals(original.scheduledTime));
      expect(restored.deliveryMode, equals(original.deliveryMode));
      expect(restored.venueOrLink, equals(original.venueOrLink));
      expect(restored.status, equals(original.status));
      expect(restored.candidateAvailable, equals(original.candidateAvailable));
      expect(restored.chairpersonNomineeId, equals(original.chairpersonNomineeId));
      expect(restored.chairpersonName, equals(original.chairpersonName));
      expect(restored.chairpersonConfirmed, equals(original.chairpersonConfirmed));
      expect(restored.actualDispatchDate, equals(original.actualDispatchDate));
      expect(restored.readingDueDate, equals(original.readingDueDate));
      expect(restored.memberAvailabilities.length, equals(2));
      expect(restored.memberAvailabilities.first.nomineeId, equals('NOM-EXT-001'));
      expect(restored.memberAvailabilities.first.alternativeDates, equals(['2026-11-21', '2026-11-22']));
      expect(restored.clashRecords.length, equals(1));
      expect(restored.clashRecords.first.severity, equals(ClashSeverity.warning));
      expect(restored.clashRecords.first.isResolved, isTrue);
    });

    // ------------------------------------------------------------------------
    // 16. Stable Nominee ID Preserved Through Scheduling State Persistence
    // ------------------------------------------------------------------------
    test('16. Stable Nominee ID preserved through ExaminerNominee and scheduling state persistence', () {
      const nominee = ExaminerNominee(
        id: 'NOM-STABLE-8809-01',
        name: 'Prof. Dr. Stable Assessor',
        role: 'External Assessor 1',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'Educational Psychology',
      );

      expect(nominee.id, equals('NOM-STABLE-8809-01'));
      expect(nominee.effectiveId, equals('NOM-STABLE-8809-01'));

      final availability = PanelMemberAvailability(
        nomineeId: nominee.effectiveId,
        displayName: nominee.name,
        role: nominee.role,
        isExternal: true,
        availabilityStatus: 'Confirmed',
        isConfirmed: true,
      );

      expect(availability.nomineeId, equals('NOM-STABLE-8809-01'));

      final json = availability.toJson();
      final restoredAvailability = PanelMemberAvailability.fromJson(json);

      expect(restoredAvailability.nomineeId, equals('NOM-STABLE-8809-01'));
      expect(restoredAvailability.displayName, equals('Prof. Dr. Stable Assessor'));
      expect(restoredAvailability.isExternal, isTrue);
    });
  });
}
