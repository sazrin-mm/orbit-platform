import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Governance 005 — PGC Decision Methods & Circular Resolution Governance', () {
    test('Rule 1 & 17: Faculty to PGC Decision Method mapping', () {
      expect(PgcDecisionMethodHelper.resolveForFaculty('FTAS'), PgcDecisionMethod.circularResolution);
      expect(PgcDecisionMethodHelper.resolveForFaculty('Faculty of Technology and Applied Sciences'), PgcDecisionMethod.circularResolution);
      expect(PgcDecisionMethodHelper.resolveForFaculty('FCA'), PgcDecisionMethod.circularResolution);
      expect(PgcDecisionMethodHelper.resolveForFaculty('Faculty of Computing and Analytics'), PgcDecisionMethod.circularResolution);

      expect(PgcDecisionMethodHelper.resolveForFaculty('FoE'), PgcDecisionMethod.meeting);
      expect(PgcDecisionMethodHelper.resolveForFaculty('Faculty of Education'), PgcDecisionMethod.meeting);
      expect(PgcDecisionMethodHelper.resolveForFaculty('FBM'), PgcDecisionMethod.meeting);
      expect(PgcDecisionMethodHelper.resolveForFaculty('Faculty of Business and Management'), PgcDecisionMethod.meeting);
      expect(PgcDecisionMethodHelper.resolveForFaculty('FSSH'), PgcDecisionMethod.meeting);
    });

    test('Rule 3 & 4: Four official Circular Voting Options and comment validation rules', () {
      expect(CircularVoteOption.agree.label, 'Agree');
      expect(CircularVoteOption.agree.malayLabel, 'Setuju');
      expect(CircularVoteOption.agree.isSupport, isTrue);
      expect(CircularVoteOption.agree.requiresComment, isFalse);

      expect(CircularVoteOption.agreeWithAmendment.label, 'Agree with Amendment');
      expect(CircularVoteOption.agreeWithAmendment.malayLabel, 'Setuju dengan Pindaan');
      expect(CircularVoteOption.agreeWithAmendment.isSupport, isTrue);
      expect(CircularVoteOption.agreeWithAmendment.requiresComment, isTrue);

      expect(CircularVoteOption.disagree.label, 'Disagree');
      expect(CircularVoteOption.disagree.malayLabel, 'Tidak Setuju');
      expect(CircularVoteOption.disagree.isSupport, isFalse);
      expect(CircularVoteOption.disagree.requiresComment, isTrue);

      expect(CircularVoteOption.abstain.label, 'Abstain');
      expect(CircularVoteOption.abstain.malayLabel, 'Berkecuali');
      expect(CircularVoteOption.abstain.isSupport, isFalse);
      expect(CircularVoteOption.abstain.requiresComment, isFalse);
    });

    test('Rule 5, 6 & 7: Quorum, Recusal (COI) exclusion, and Support Threshold calculations', () {
      // 5 total members, 1 recused COI -> 4 eligible voting members
      final votes = [
        CircularVoteRecord(
          memberId: 'MEM-001',
          memberName: 'Prof. Dr. Mansor Fadzil',
          memberRole: 'Dean / PGC Chair',
          voteOption: CircularVoteOption.agree,
          timestamp: '06 Sep 2026, 10:00 AM',
        ),
        CircularVoteRecord(
          memberId: 'MEM-002',
          memberName: 'Assoc. Prof. Dr. Siti Aminah',
          memberRole: 'Deputy Dean (Academic)',
          voteOption: CircularVoteOption.agreeWithAmendment,
          comment: 'Subject to verification of co-supervisor institutional consent.',
          timestamp: '06 Sep 2026, 11:30 AM',
        ),
        CircularVoteRecord(
          memberId: 'MEM-003',
          memberName: 'Dr. Ramesh Kumar',
          memberRole: 'Head of Postgraduate Studies',
          voteOption: CircularVoteOption.agree,
          timestamp: '06 Sep 2026, 02:15 PM',
        ),
        CircularVoteRecord(
          memberId: 'MEM-004',
          memberName: 'Dr. Noraini binti Ahmad',
          memberRole: 'Programme Coordinator',
          // Has not voted yet
        ),
        CircularVoteRecord(
          memberId: 'MEM-005',
          memberName: 'Prof. Dr. Tan Chong Beng',
          memberRole: 'Faculty Senior Member',
          isRecused: true,
          recusalReason: 'Main supervisor of candidate',
        ),
      ];

      final state = CircularResolutionState(
        cycleCode: 'PGC Cycle 09/2026',
        caseId: 'GOV-PGC-011',
        votingOpenedAt: '05 Sep 2026, 09:00 AM',
        votingDeadline: '10 Sep 2026, 05:00 PM',
        votes: votes,
      );

      // Quorum & Denominator Checks
      expect(state.totalMembersCount, 5);
      expect(state.recusedCount, 1);
      expect(state.eligibleVoterCount, 4); // 5 - 1 = 4
      expect(state.responseCount, 3); // 3 of 4 responded
      expect(state.participationPercentage, 75.0); // 3 / 4 = 75%
      expect(state.requiredResponsesCount, 3); // ceil(4 * 0.75) = 3
      expect(state.isParticipationThresholdMet, isTrue);

      // Support Checks
      expect(state.agreeCount, 2);
      expect(state.agreeWithAmendmentCount, 1);
      expect(state.supportCount, 3); // 2 + 1 = 3
      expect(state.supportPercentage, 75.0); // 3 / 4 = 75%
      expect(state.requiredSupportCount, 3); // Strictly > 50% of 4 eligible voters requires at least 3 supporters (2 of 4 is only 50%)
      expect(state.isSupportThresholdMet, isTrue);

      // Computed Status
      expect(state.computedStatus, CircularResolutionStatus.supportedWithAmendmentPendingChair);
    });

    test('Rule 8 & 9: Amendment Classification and Material Re-Circulation rule', () {
      final vm = GovernanceViewModel();
      final ftasCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-011');
      expect(ftasCase.isCircularResolution, isTrue);

      // Dean classifies amendment as Material
      vm.setCircularAmendmentClassification(
        caseId: 'GOV-PGC-011',
        classification: AmendmentClassification.material,
        chairNotes: 'Proposed change requires full panel re-review.',
        chairName: 'Prof. Dr. Mansor Fadzil',
      );

      final updatedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-011');
      expect(updatedCase.circularResolution?.amendmentClassification, AmendmentClassification.material);
      expect(updatedCase.circularResolution?.computedStatus, CircularResolutionStatus.reCirculationRequired);
    });

    test('Rule 10 & 11: Dean Confirmation creates Canonical PgcDecisionSnapshot & unlocks MJPAU', () {
      final vm = GovernanceViewModel();
      
      // Reset FTAS case amendment to minor
      vm.setCircularAmendmentClassification(
        caseId: 'GOV-PGC-011',
        classification: AmendmentClassification.minor,
        chairNotes: 'Minor administrative verification required before thesis dispatch.',
        chairName: 'Prof. Dr. Mansor Fadzil',
      );

      // Dean confirms Circular Resolution
      vm.confirmCircularResolution(
        caseId: 'GOV-PGC-011',
        chairName: 'Prof. Dr. Mansor Fadzil',
        chairNotes: 'Resolusi Pekeliling PGC disahkan dengan pindaan minor.',
        amendmentClassification: AmendmentClassification.minor,
      );

      final confirmedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-011');
      expect(confirmedCase.pgcDecisionSnapshot, isNotNull);
      expect(confirmedCase.pgcDecisionSnapshot?.decisionMethod, 'Circular Resolution');
      expect(confirmedCase.pgcDecisionSnapshot?.confirmedBy, 'Prof. Dr. Mansor Fadzil');
      expect(confirmedCase.pgcDecisionSnapshot?.decision, 'Diperakukan dengan Pindaan');
      expect(confirmedCase.pgcDecisionSnapshot?.isLocked, isTrue);
      expect(confirmedCase.circularResolution?.isClosed, isTrue);

      // Verify canonical decision record exists in view model decision records
      expect(vm.decisionRecords.any((d) => d.caseId == 'GOV-PGC-011'), isTrue);
    });

    test('Rule 4 & 5: Vote Revision Audit Logging', () {
      final vm = GovernanceViewModel();

      vm.sendForCircularResolution(
        caseIds: ['GOV-PGC-012'],
        faculty: 'Faculty of Computing and Analytics (FCA)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Nor Munira Binti Mahmood',
      );

      // Step 1: Member MEM-003 casts initial vote 'agree' on GOV-PGC-012 (FCA)
      vm.submitCircularVote(
        caseId: 'GOV-PGC-012',
        memberId: 'MEM-003',
        memberName: 'Dr. Salimah binti Omar',
        memberRole: 'Internal Member',
        voteOption: CircularVoteOption.agree,
        comment: 'Initial agreement with assessor pool.',
      );

      final firstVotedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-012');
      final firstVote = firstVotedCase.circularResolution?.votes.firstWhere((v) => v.memberId == 'MEM-003');
      expect(firstVote?.voteOption, CircularVoteOption.agree);
      expect(firstVotedCase.circularResolution?.revisionHistory.isEmpty, isTrue);

      // Step 2: Member MEM-003 revises vote to 'agreeWithAmendment'
      vm.submitCircularVote(
        caseId: 'GOV-PGC-012',
        memberId: 'MEM-003',
        memberName: 'Dr. Salimah binti Omar',
        memberRole: 'Internal Member',
        voteOption: CircularVoteOption.agreeWithAmendment,
        comment: 'Recommend appointing secondary co-examiner.',
      );

      final revisedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-012');
      final revisedVote = revisedCase.circularResolution?.votes.firstWhere((v) => v.memberId == 'MEM-003');
      expect(revisedVote?.voteOption, CircularVoteOption.agreeWithAmendment);
      expect(revisedVote?.comment, 'Recommend appointing secondary co-examiner.');

      // Check revision history recorded previous vote
      expect(revisedCase.circularResolution?.revisionHistory.isNotEmpty, isTrue);
      final rev = revisedCase.circularResolution?.revisionHistory.last;
      expect(rev?.memberId, 'MEM-003');
      expect(rev?.previousVoteOption, CircularVoteOption.agree);
      expect(rev?.previousComment, 'Initial agreement with assessor pool.');
      expect(rev?.newVoteOption, CircularVoteOption.agreeWithAmendment);
      expect(rev?.newComment, 'Recommend appointing secondary co-examiner.');
    });

    test('Rule 16: PGC Pre-Read publication state for Meeting Mode cases', () {
      final vm = GovernanceViewModel();
      final meetingCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006'); // Kavitha / FoE
      expect(meetingCase.isMeetingMode, isTrue);
      expect(meetingCase.paper.isPreReadPublished, isTrue);
      expect(meetingCase.paper.publicationState, 'Published for PGC Pre-Read');
    });
  });
}
