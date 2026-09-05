import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:orbit_platform/shared/widgets/orbit_badge.dart';

void main() {
  group('DashboardViewModel Unit Tests (ORB-UI-M01 Revision 06)', () {
    late DashboardViewModel viewModel;

    setUp(() {
      viewModel = DashboardViewModel();
    });

    test('Initializes with 7 Governance Pipeline stages', () {
      expect(viewModel.governancePipeline.length, 7);
      expect(viewModel.governancePipeline.first.stageKey, 'ready_pgc');
      expect(viewModel.governancePipeline.first.count, 3);
      expect(viewModel.governancePipeline.first.targetRoute, 'applications_ready_pgc');

      // Check M03 handoff boundary flags
      final pgcScheduled = viewModel.governancePipeline.firstWhere((s) => s.stageKey == 'pgc_scheduled');
      expect(pgcScheduled.isM03Handoff, true);
      expect(pgcScheduled.count, 1);

      final mjpauApproved = viewModel.governancePipeline.firstWhere((s) => s.stageKey == 'mjpau_approved');
      expect(mjpauApproved.count, 5);
      expect(mjpauApproved.targetRoute, 'mjpau_approved_queue');
    });

    test('Loads 5 Post-MJPAU Approved Handoff cases with filtering', () {
      expect(viewModel.mjpauApprovedHandoffItems.length, 5);
      expect(viewModel.filteredMjpauHandoffItems.length, 5);

      // Filter by Unassigned
      viewModel.setMjpauFilter('Unassigned');
      expect(viewModel.filteredMjpauHandoffItems.length, 1);
      expect(viewModel.filteredMjpauHandoffItems.first.candidateName, 'Lim Wei Kang');

      // Filter by Overdue
      viewModel.setMjpauFilter('Overdue');
      expect(viewModel.filteredMjpauHandoffItems.length, 1);
      expect(viewModel.filteredMjpauHandoffItems.first.isOverdue, true);

      // Filter by Scheduling Required
      viewModel.setMjpauFilter('Scheduling Required');
      expect(viewModel.filteredMjpauHandoffItems.length, 3);

      // Reset filter
      viewModel.setMjpauFilter('All');
      expect(viewModel.filteredMjpauHandoffItems.length, 5);
    });

    test('Assigns operational ownership to MJPAU Approved case using 4-tier model', () {
      final unassignedItem = viewModel.mjpauApprovedHandoffItems.firstWhere((i) => i.id == 'APP-2026-0094');
      expect(unassignedItem.primaryOwner, 'Unassigned');

      viewModel.assignHandoffCase('APP-2026-0094', 'Prototype Staff A', 'Prototype Staff B');

      final updatedItem = viewModel.mjpauApprovedHandoffItems.firstWhere((i) => i.id == 'APP-2026-0094');
      expect(updatedItem.primaryOwner, 'Prototype Staff A');
      expect(updatedItem.backupOwner, 'Prototype Staff B');
      expect(updatedItem.operationalStage, 'Assigned for Scheduling / Release');
    });

    test('Loads 5 Session Scheduling items (FLM-001 / DEC-404) with clash detection', () {
      expect(viewModel.sessionSchedulingItems.length, 5);

      // Verify clash cases
      final clashCases = viewModel.sessionSchedulingItems.where((i) => i.hasClash).toList();
      expect(clashCases.length, 2);

      // Filter by Action Required
      viewModel.setSchedulingFilter('Action Required');
      expect(viewModel.filteredSchedulingItems.length, 2);

      // Filter by Date Agreed
      viewModel.setSchedulingFilter('Date Agreed');
      expect(viewModel.filteredSchedulingItems.length, 1);
      expect(viewModel.filteredSchedulingItems.first.candidateName, 'Ahmad Razak');

      // Filter by Alternative Dates
      viewModel.setSchedulingFilter('Alternative Dates');
      expect(viewModel.filteredSchedulingItems.length, 3);

      // Assign scheduling officer
      viewModel.assignSchedulingOwner('SCH-2026-04', 'Prototype Staff C');
      final updatedSch = viewModel.sessionSchedulingItems.firstWhere((i) => i.id == 'SCH-2026-04');
      expect(updatedSch.primaryOwner, 'Prototype Staff C');
    });

    test('Loads 6 Automated Reminder & Escalation streams with autonomous execution model', () {
      expect(viewModel.reminderStreams.length, 6);

      final assessorStream = viewModel.reminderStreams.firstWhere((s) => s.id == 'rem_assessor');
      expect(assessorStream.activeCount, 4);
      expect(assessorStream.statusLabel, 'Reminder Active');
      expect(assessorStream.requiresManualIntervention, true);

      final totalEscalations = viewModel.reminderStreams.fold(0, (sum, s) => sum + s.escalationsCount);
      expect(totalEscalations, 5);
    });

    test('Enhanced Upcoming Sessions expose primary ownership and panel confirmation', () {
      final sessions = viewModel.filteredUpcomingSessions;
      expect(sessions.length, 5);

      expect(sessions[0].primaryOwner, 'Sarah M.');
      expect(sessions[0].panelConfirmationLabel, '3/3 Confirmed');
      expect(sessions[0].panelConfirmationVariant, OrbitBadgeVariant.success);

      expect(sessions[1].primaryOwner, 'David K.');
      expect(sessions[1].schedulingStatusLabel, 'Notice Pending');
    });
  });
}
