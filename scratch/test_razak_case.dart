import 'dart:io';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';

void main() async {
  final appVm = ApplicationsViewModel();
  final govVm = GovernanceViewModel();
  govVm.reconcileWithApplicationsViewModel(appVm);

  final razakCase = govVm.cases.where((c) => c.candidateName.contains('Ahmad Razak')).firstOrNull;
  if (razakCase == null) {
    print('Ahmad Razak case not found!');
    return;
  }
  print('Case ID: ${razakCase.id}');
  print('Programme: ${razakCase.programme}');
  print('ProgrammeShortForm: ${razakCase.programmeShortForm}');
  print('Pool count: ${razakCase.paper.assessorProposalPool.length}');
  for (final n in razakCase.paper.assessorProposalPool) {
    print('  - ${n.name}: status=${n.nominationStatus}, role=${n.role}');
  }
}
