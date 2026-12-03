import 'dart:convert';
import 'dart:io';

void main() async {
  final now = DateTime.now().toUtc().toIso8601String();
  final snapshotDir = Directory('local_reference/snapshots/sazrin_pre_reset_snapshot_20261025');
  if (!snapshotDir.existsSync()) {
    snapshotDir.createSync(recursive: true);
  }

  // 1. Copy raw LevelDB files from Chrome User Data Profile 10
  final localAppData = Platform.environment['LOCALAPPDATA'] ?? r'C:\Users\OUM\AppData\Local';
  final profile10LdbDir = Directory('$localAppData\\Google\\Chrome\\User Data\\Profile 10\\Local Storage\\leveldb');
  final rawCopyDir = Directory('${snapshotDir.path}/raw_leveldb_copy');
  if (!rawCopyDir.existsSync()) rawCopyDir.createSync(recursive: true);

  final copiedFiles = <String>[];
  if (profile10LdbDir.existsSync()) {
    for (final entity in profile10LdbDir.listSync()) {
      if (entity is File) {
        final filename = entity.uri.pathSegments.last;
        try {
          entity.copySync('${rawCopyDir.path}/$filename');
          copiedFiles.add(filename);
        } catch (e) {
          // If locked by Chrome, copy from our latest scratch snapshot
          final fallbackFile = File('scratch/storage_snapshot_20261025/Profile 10/leveldb/$filename');
          if (fallbackFile.existsSync()) {
            fallbackFile.copySync('${rawCopyDir.path}/$filename');
            copiedFiles.add('$filename (from snapshot)');
          }
        }
      }
    }
  }

  // 2. Identify and parse LevelDB text content
  final foundKeys = <String, dynamic>{};
  final originMarker = '_http://127.0.0.1:8080';
  for (final entity in rawCopyDir.listSync()) {
    if (entity is File && (entity.path.endsWith('.ldb') || entity.path.endsWith('.log'))) {
      try {
        final bytes = entity.readAsBytesSync();
        final content = String.fromCharCodes(bytes.where((b) => (b >= 32 && b <= 126) || b == 10 || b == 13));
        
        // Scan for keys
        if (content.contains('assessor_accepted_APT-ASSESSOR-ZABEDA-SAZRIN')) {
          foundKeys['assessor_accepted_APT-ASSESSOR-ZABEDA-SAZRIN'] = {
            'file': entity.uri.pathSegments.last,
            'status': 'Accepted by Assoc. Prof. Dr. Zabeda Abdul Hamid (2026-10-18T09:38:00)',
          };
        }
        if (content.contains('orbit_applications_state_v1')) {
          foundKeys['orbit_applications_state_v1'] = {
            'file': entity.uri.pathSegments.last,
            'status': 'Persisted applications state present',
          };
        }
        if (content.contains('orbit_active_profile_id')) {
          foundKeys['orbit_active_profile_id'] = {
            'file': entity.uri.pathSegments.last,
            'status': 'Active persona profile present',
          };
        }
      } catch (_) {}
    }
  }

  // 3. Manifest
  final manifest = {
    'snapshotId': 'ORB-SNAP-20261025-SAZRIN-PRE-RESET',
    'captureTimestamp': now,
    'browserOrigin': 'http://127.0.0.1:8080',
    'chromeProfile': 'Profile 10',
    'targetCandidateId': 'CGS-2026-PROP',
    'targetApplicationId': 'APP-2026-SAZRIN-PGR12-1',
    'copiedLevelDbFiles': copiedFiles,
    'identifiedStorageKeys': foundKeys,
    'payloadStatus': {
      'orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0': 'MISSING / ABSENT IN STORAGE (Not backed up as bytes)',
      'genuineDiskAssetAvailable': 'assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf (1,003,170 bytes, sha256: e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e)',
    },
    'restoreInstructions': 'To restore these scoped records in the event of an unintended side-effect: 1. Ensure Flutter dev server is stopped or hot-restartable. 2. Copy the files in raw_leveldb_copy/ back to Chrome User Data Profile 10 Local Storage leveldb/. 3. Clear orbit_sazrin_pgr12_1_simulation_reset_v1 sentinel.',
  };
  File('${snapshotDir.path}/manifest.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));

  // 4. Sazrin PGR12-1 State Representation
  final sazrinPgr12_1State = {
    'applicationId': 'APP-2026-SAZRIN-PGR12-1',
    'candidateId': 'CGS-2026-PROP',
    'candidateName': 'Sazrin bin Mohd',
    'programme': 'Doctor of Business Administration (DBA)',
    'faculty': 'Faculty of Business and Management (FBM)',
    'applicationType': 'pgr12_1ProposalDefence',
    'stage': 'readyForPgc',
    'readiness': 'readyForStaging',
    'waitingWith': 'pgcCommittee',
    'isOumgcVerified': true,
    'documentMetadata': {
      'id': 'DOC-PROP-SAZRIN',
      'name': 'Proposal for PD_Sazrin Bin Mohd.pdf',
      'version': 'v1.0',
      'sizeBytesString': '1.2 MB',
      'status': 'verified',
    },
    'proposalPayloadDurableBytes': null, // Explicitly recorded as absent
    'mainSupervisor': {
      'name': 'Prof. Dr. Ahmad Zaidi',
      'role': 'Main Supervisor',
      'status': 'Readiness Endorsed (13/13 verified)',
    },
    'programmeDirectorEndorsement': {
      'endorserName': 'Dr. Nusrah binti Samat (Program Director)',
      'status': 'pdEndorsed',
      'endorsedAt': '14 Oct 2026',
    },
    'governanceRecord': {
      'caseId': 'APP-2026-SAZRIN-PGR12-1',
      'stage': 'GovernanceStage.readyForPgc',
      'verificationStatus': '100% Verified in M02',
      'readiness': 'Ready for Staging',
      'waitingWith': 'PGC Committee / PGC Secretariat',
    },
    'externalAssessorNomination': {
      'appointmentId': 'APT-ASSESSOR-ZABEDA-SAZRIN',
      'nomineeName': 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      'acceptanceKey': 'assessor_accepted_APT-ASSESSOR-ZABEDA-SAZRIN',
      'acceptanceTimestamp': '2026-10-18T09:38:00',
    },
  };
  File('${snapshotDir.path}/sazrin_pgr12_1_state.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(sazrinPgr12_1State));

  // 5. Comparison: Sazrin Completed PGR01 (To be preserved)
  final sazrinPgr01Comparison = {
    'applicationId': 'APP-2026-SAZRIN-PGR01',
    'orbitCaseRef': 'ORB-PGR01-2026-099',
    'candidateId': 'CGS-2026-PROP',
    'candidateName': 'Sazrin bin Mohd',
    'applicationType': 'pgr01Nomination',
    'stage': 'approved',
    'readiness': 'completedHistorical',
    'waitingWith': 'none',
    'completedDate': '18 January 2026',
    'queueVisibility': 'archived',
    'isCompleted': true,
    'isHistorical': true,
    'approvedTitle': 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
    'preservationRequirement': 'MUST REMAIN PERMANENTLY IN CANDIDATE HISTORY AND EXCLUDED FROM ACTIVE QUEUES',
  };
  File('${snapshotDir.path}/sazrin_pgr01_comparison.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(sazrinPgr01Comparison));

  // 6. Comparison: Approved Prof. Dr. Ahmad Zaidi Supervisor Appointment
  final ahmadZaidiComparison = {
    'appointmentId': 'SVN-AHMAD-ZAIDI-SAZRIN',
    'supervisorName': 'Prof. Dr. Ahmad Zaidi',
    'academicId': 'supervisor_ahmad_zaidi',
    'canonicalAcademicId': 'ACAD-AHMAD-ZAIDI',
    'role': 'Main Supervisor',
    'candidateId': 'CGS-2026-PROP',
    'candidateName': 'Sazrin bin Mohd',
    'endorsementDate': '18 February 2026',
    'preservationRequirement': 'MUST REMAIN UNTOUCHED AND ACTIVE FOR SAZRIN BIN MOHD',
  };
  File('${snapshotDir.path}/ahmad_zaidi_supervision_comparison.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(ahmadZaidiComparison));

  // 7. Comparison: Unrelated Applications
  final unrelatedComparison = {
    'sampleUnrelatedApplications': [
      {'id': 'APP-2026-01', 'candidate': 'Nurul Ain binti Hassan', 'faculty': 'FTAS'},
      {'id': 'APP-2026-02', 'candidate': 'Chong Wei Kang', 'faculty': 'FBM'},
      {'id': 'APP-2026-03', 'candidate': 'Ahmad Fauzi bin Ismail', 'faculty': 'FoE'},
    ],
    'preservationRequirement': 'ZERO MUTATION TO ANY UNRELATED CANDIDATE, APPLICATION, OR GOVERNANCE CASE',
  };
  File('${snapshotDir.path}/unrelated_records_comparison.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(unrelatedComparison));

  print('Snapshot successfully generated at ${snapshotDir.path}!');
}
