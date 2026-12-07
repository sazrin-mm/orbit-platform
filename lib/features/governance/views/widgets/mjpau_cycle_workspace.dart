import 'package:flutter/material.dart';
import '../../view_models/governance_view_model.dart';
import 'faculty_mjpau_landing_view.dart';
import 'faculty_mjpau_workspace_view.dart';

/// Top-level MJPAU Cycle Workspace connecting Faculty Landing View & Faculty-Scoped Workspaces.
class MjpauCycleWorkspace extends StatelessWidget {
  const MjpauCycleWorkspace({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final selectedFaculty = viewModel.selectedMjpauFaculty;

    if (selectedFaculty == null || selectedFaculty == 'All') {
      return FacultyMjpauLandingView(
        viewModel: viewModel,
        onSelectFaculty: (faculty) => viewModel.selectMjpauFaculty(faculty),
      );
    }

    return FacultyMjpauWorkspaceView(
      faculty: selectedFaculty,
      viewModel: viewModel,
      onBackToLanding: () => viewModel.selectMjpauFaculty(null),
    );
  }
}
