import 'dart:convert';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  SharedStorageService.clear();
  final vm = ApplicationsViewModel();
  print('Initial apps count: ${vm.applications.length}');

  // Find Sazrin app
  final sazrinApp = vm.applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR12-1').firstOrNull;
  print('Sazrin app exists initially: ${sazrinApp != null}');
  if (sazrinApp != null) {
    print('Sazrin stage: ${sazrinApp.stage}');
    print('Sazrin proposalChecklist is null: ${sazrinApp.proposalChecklist == null}');
  }

  // Create a checklist with items 1, 2, 3 checked
  final items = authoritativeProposalFormattingChecklist.map((it) {
    if (it.number == 1 || it.number == 2 || it.number == 13) {
      return it.copyWith(isCandidateCompliant: true);
    }
    return it.copyWith(isCandidateCompliant: false);
  }).toList();

  print('Calling saveCandidatePgr12_1Draft...');
  final savedApp = vm.saveCandidatePgr12_1Draft(
    candidateId: 'CGS-2026-PROP',
    candidateName: 'Sazrin bin Mohd',
    candidateEmail: 'sazrin.mohd@oum.edu.my',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Business Administration (DBA)',
    researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
    supervisors: sazrinApp?.supervisors ?? [],
    actualWordCount: 32045,
    proposalChecklist: items,
    isCandidateDeclared: true,
    applicationId: 'APP-2026-SAZRIN-PGR12-1',
  );

  print('savedApp.proposalChecklist null: ${savedApp.proposalChecklist == null}');
  print('savedApp.isCandidateDeclared: ${savedApp.isCandidateDeclared}');

  final inMemoryApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
  print('inMemoryApp.proposalChecklist null: ${inMemoryApp.proposalChecklist == null}');
  print('inMemoryApp.isCandidateDeclared: ${inMemoryApp.isCandidateDeclared}');

  // Read from storage
  final loadedApps = ApplicationStorageService.loadApplications();
  final loadedSazrin = loadedApps?.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
  print('loadedSazrin null: ${loadedSazrin == null}');
  if (loadedSazrin != null) {
    print('loadedSazrin.isCandidateDeclared: ${loadedSazrin.isCandidateDeclared}');
    print('loadedSazrin.proposalChecklist null: ${loadedSazrin.proposalChecklist == null}');
    if (loadedSazrin.proposalChecklist != null) {
      print('loadedSazrin compliant items: ${loadedSazrin.proposalChecklist!.where((i) => i.isCandidateCompliant).map((i) => i.number).toList()}');
    }
  }
}
