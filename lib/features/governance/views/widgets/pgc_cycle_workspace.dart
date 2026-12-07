import 'package:flutter/material.dart';
import '../../view_models/governance_view_model.dart';
import 'faculty_pgc_landing_view.dart';
import 'faculty_pgc_workspace_view.dart';

/// Top-level PGC Cycle Workspace connecting Faculty Landing View & Faculty-Scoped Workspaces.
class PgcCycleWorkspace extends StatelessWidget {
  const PgcCycleWorkspace({
    super.key,
    required this.viewModel,
    required this.onNavigateToApplications,
  });

  final GovernanceViewModel viewModel;
  final VoidCallback onNavigateToApplications;

  @override
  Widget build(BuildContext context) {
    final selectedFaculty = viewModel.selectedFaculty;

    if (selectedFaculty == null || selectedFaculty == 'All') {
      return FacultyPgcLandingView(
        viewModel: viewModel,
        onSelectFaculty: (faculty) => viewModel.selectFaculty(faculty),
        onNavigateToApplications: onNavigateToApplications,
      );
    }

    return FacultyPgcWorkspaceView(
      faculty: selectedFaculty,
      viewModel: viewModel,
      onBackToLanding: () => viewModel.selectFaculty(null),
      onNavigateToApplications: onNavigateToApplications,
    );
  }
}
