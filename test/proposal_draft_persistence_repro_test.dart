import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String candId = 'CGS-2026-PROP';
  const String candName = 'Sazrin bin Mohd';
  const String appId = 'APP-2026-SAZRIN-PGR12-1';

  setUp(() {
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession(clearPersistent: true);
    ApplicationStorageService.clearStorage();
  });

  test('Trace production path: Save Draft -> Browser Refresh (new VM) -> Reopen Modal', () async {
    // 1. Initial ViewModel instance before user edit
    final vm1 = ApplicationsViewModel();
    // Authorized reset executed once on fresh install
    expect(ApplicationStorageService.isAuthorisedResetExecuted(), isTrue);

    // 2. Candidate prepares checklist: ticks 1, 2, 4. Leaves others unticked.
    final initialItems = vm1.getProposalChecklist(candId);
    final userChecklist = initialItems.map((item) {
      if (item.number == 1 || item.number == 2 || item.number == 4) {
        return item.copyWith(isCandidateCompliant: true);
      }
      return item.copyWith(isCandidateCompliant: false);
    }).toList();

    const bool userDeclaration = true;
    const int userWordCount = 32045;

    // 3. User clicks Save Draft
    vm1.saveCandidatePgr12_1Draft(
      candidateId: candId,
      candidateName: candName,
      candidateEmail: 'sazrin@oum.edu.my',
      faculty: 'Faculty of Business and Management',
      programme: 'Doctor of Business Administration (DBA)',
      researchTitle: 'Strategic Agility in Malaysian SMEs',
      supervisors: [
        AcademicSupervisor(
          name: 'Prof. Dr. Ahmad Zaidi',
          role: 'Main Supervisor',
          affiliation: 'Open University Malaysia (OUM)',
        ),
      ],
      actualWordCount: userWordCount,
      isCandidateDeclared: userDeclaration,
      proposalChecklist: userChecklist,
      documents: [
        VersionedDocument(
          id: 'DOC-$candId-PROP-01',
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          fileType: 'PDF',
          version: 'v1.0',
          uploadedBy: '$candName (Candidate)',
          uploadedDate: '25 Oct 2026',
          sizeBytesString: '1,003,441 bytes',
          status: DocumentStatus.verified,
        ),
      ],
      applicationId: appId,
    );

    // Verify VM1 has saved it
    final appVm1 = vm1.applications.firstWhere((a) => a.id == appId);
    expect(appVm1.actualWordCount, equals(32045));
    expect(appVm1.isCandidateDeclared, isTrue);
    expect(appVm1.proposalChecklist!.firstWhere((i) => i.number == 1).isCandidateCompliant, isTrue);
    expect(appVm1.proposalChecklist!.firstWhere((i) => i.number == 2).isCandidateCompliant, isTrue);
    expect(appVm1.proposalChecklist!.firstWhere((i) => i.number == 3).isCandidateCompliant, isFalse);
    expect(appVm1.proposalChecklist!.firstWhere((i) => i.number == 4).isCandidateCompliant, isTrue);

    // Check raw stored string in SharedStorageService
    final rawStored = SharedStorageService.getString(ApplicationStorageService.kApplicationsStorageKey);
    print('Raw stored applications JSON length: ${rawStored?.length}');
    expect(rawStored, isNotNull);

    // 4. BROWSER REFRESH: Create fresh ViewModel instance vm2
    final vm2 = ApplicationsViewModel();
    
    // Check if Sazrin case exists in vm2
    final appVm2 = vm2.applications.where((a) => a.id == appId).firstOrNull;
    print('VM2 Sazrin app found: ${appVm2 != null}');
    if (appVm2 != null) {
      print('VM2 Sazrin wordCount: ${appVm2.actualWordCount}');
      print('VM2 Sazrin isCandidateDeclared: ${appVm2.isCandidateDeclared}');
      print('VM2 Sazrin proposalChecklist: ${appVm2.proposalChecklist?.map((i) => "${i.number}:${i.isCandidateCompliant}").toList()}');
    }

    expect(appVm2, isNotNull);
    expect(appVm2!.actualWordCount, equals(32045));
    expect(appVm2.isCandidateDeclared, isTrue);
    expect(appVm2.proposalChecklist, isNotNull);
    expect(appVm2.proposalChecklist!.firstWhere((i) => i.number == 1).isCandidateCompliant, isTrue);
    expect(appVm2.proposalChecklist!.firstWhere((i) => i.number == 2).isCandidateCompliant, isTrue);
    expect(appVm2.proposalChecklist!.firstWhere((i) => i.number == 3).isCandidateCompliant, isFalse);
    expect(appVm2.proposalChecklist!.firstWhere((i) => i.number == 4).isCandidateCompliant, isTrue);

    // 5. Now check what getProposalChecklist and getCandidatePgr12_1Declaration return on vm2
    final vm2Checklist = vm2.getProposalChecklist(candId, applicationId: appId);
    final vm2Declaration = vm2.getCandidatePgr12_1Declaration(candId, applicationId: appId);
    
    print('vm2 getProposalChecklist item 1: ${vm2Checklist.firstWhere((i) => i.number == 1).isCandidateCompliant}');
    print('vm2 getProposalChecklist item 2: ${vm2Checklist.firstWhere((i) => i.number == 2).isCandidateCompliant}');
    print('vm2 getProposalChecklist item 3: ${vm2Checklist.firstWhere((i) => i.number == 3).isCandidateCompliant}');
    print('vm2 getProposalChecklist item 4: ${vm2Checklist.firstWhere((i) => i.number == 4).isCandidateCompliant}');
    print('vm2 getCandidatePgr12_1Declaration: $vm2Declaration');

    expect(vm2Declaration, isTrue);
    expect(vm2Checklist.firstWhere((i) => i.number == 1).isCandidateCompliant, isTrue);
    expect(vm2Checklist.firstWhere((i) => i.number == 2).isCandidateCompliant, isTrue);
    expect(vm2Checklist.firstWhere((i) => i.number == 3).isCandidateCompliant, isFalse);
    expect(vm2Checklist.firstWhere((i) => i.number == 4).isCandidateCompliant, isTrue);
  });
}
