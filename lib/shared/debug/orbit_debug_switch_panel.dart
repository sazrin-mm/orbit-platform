import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../features/applications/views/applications_centre_view.dart';
import '../../features/candidate/views/candidate_portal_view.dart';
import '../../features/dashboard/views/dashboard_view.dart';
import '../../features/programme_director/views/programme_director_action_view.dart';
import '../../features/supervision/views/academic_home_view.dart';
import '../../features/supervision/views/academic_profile_view.dart';
import '../../features/supervision/views/assessor_workspace_view.dart';
import '../../features/supervision/views/supervisor_workspace_view.dart';
import '../../features/candidate/views/candidate_profile_view.dart';
import '../../features/candidate/views/candidate_supervision_view.dart';
import '../../features/candidate/views/admin_candidate_360_view.dart';
import '../../features/supervision/views/examiner_workspace_view.dart';
import '../../features/supervision/views/academic_profile_verification_view.dart';

/// Runtime tracking metrics for persona switching and workspace propagation.
class OrbitDebugTracker {
  static const String buildId = 'ORBIT-BLD-20261025-05-PERSIST';
  static int switchTransactionId = 0;
  static int? failedTransactionId;
  static int lastBoundaryTxId = 0;
  static String selectedProfileId = 'uninitialized';
  static String committedProfileId = InstitutionConfig.activeProfile.id;
  static String profileCapturedByWorkspace = 'uninitialized';
  static String rawRoute = 'home';
  static String resolvedRoute = 'home';
  static String mountedWorkspaceClass = 'uninitialized';
  static int orbitAppRebuildCount = 0;
  static int selectorCallbackCount = 0;
  static int switchHandlerCount = 0;
  static int bodyFactoryCount = 0;
  static String lastBoundaryReached = 'INITIAL';
  static String? lastSwitchException;

  /// Reactivity notifier so OrbitDebugSwitchPanel updates immediately upon any change
  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  /// Controlled test failure injector to verify transaction rollback while OrbitApp remains mounted
  static void Function(String targetProfileId, String boundary)? testSwitchFailureInjector;

  static void notify() {
    changeNotifier.value++;
  }

  static void reset() {
    switchTransactionId = 0;
    failedTransactionId = null;
    lastBoundaryTxId = 0;
    selectedProfileId = 'uninitialized';
    committedProfileId = InstitutionConfig.activeProfile.id;
    profileCapturedByWorkspace = 'uninitialized';
    rawRoute = 'home';
    resolvedRoute = 'home';
    mountedWorkspaceClass = 'uninitialized';
    orbitAppRebuildCount = 0;
    selectorCallbackCount = 0;
    switchHandlerCount = 0;
    bodyFactoryCount = 0;
    lastBoundaryReached = 'INITIAL';
    lastSwitchException = null;
    testSwitchFailureInjector = null;
    notify();
  }

  static void recordBoundary(String boundary, {int? txId}) {
    lastBoundaryReached = boundary;
    if (txId != null) {
      lastBoundaryTxId = txId;
    }
    notify();
  }

  static void recordFailure({
    required int txId,
    required String boundary,
    required String exception,
  }) {
    failedTransactionId = txId;
    lastBoundaryReached = boundary;
    lastBoundaryTxId = txId;
    lastSwitchException = exception;
    notify();
  }

  static String extractWorkspaceIdentity(Widget body) {
    if (body is CandidatePortalView) {
      return body.candidateId;
    } else if (body is CandidateProfileView) {
      return body.initialProfile?.candidateId ?? 'uninstrumented';
    } else if (body is CandidateSupervisionView) {
      return body.candidateId;
    } else if (body is DashboardView) {
      return 'manager';
    } else if (body is ApplicationsCentreView) {
      return 'manager';
    } else if (body is SupervisorWorkspaceView) {
      return body.supervisorId ?? body.supervisorName ?? 'uninstrumented';
    } else if (body is ProgrammeDirectorActionView) {
      return body.programmeDirectorId ?? body.programmeDirectorName ?? 'uninstrumented';
    } else if (body is AssessorWorkspaceView) {
      return body.academicId ?? body.assessorName ?? 'uninstrumented';
    } else if (body is ExaminerWorkspaceView) {
      return body.examinerId ?? body.examinerName ?? 'uninstrumented';
    } else if (body is AcademicHomeView) {
      return 'uninstrumented';
    } else if (body is AcademicProfileView) {
      return 'uninstrumented';
    } else if (body is AcademicProfileVerificationView) {
      return 'uninstrumented';
    } else if (body is AdminCandidate360View) {
      return 'manager';
    }
    return 'uninstrumented';
  }

  static bool isDestinationMatched(OrbitUserProfile committedProfile, Widget body) {
    final identity = extractWorkspaceIdentity(body);
    if (identity == 'uninstrumented') return false;
    if (committedProfile.isManager || committedProfile.isOfficer) {
      return identity == 'manager';
    }
    if (committedProfile.isCandidate) {
      return identity == committedProfile.candidateId || identity == committedProfile.id;
    }
    return identity == committedProfile.id ||
        identity == committedProfile.academicId ||
        identity == committedProfile.displayName;
  }
}

/// A compact, high-contrast debug panel showing values from actual runtime objects.
class OrbitDebugSwitchPanel extends StatelessWidget {
  const OrbitDebugSwitchPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: OrbitDebugTracker.changeNotifier,
      builder: (context, _, child) {
        return Container(
          key: const Key('persona_switch_debug_panel'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            border: const Border(
              top: BorderSide(color: Color(0xFF334155), width: 1),
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 10,
              fontFamily: 'monospace',
              height: 1.2,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _pill('BUILD', OrbitDebugTracker.buildId, const Color(0xFF38BDF8)),
                  const SizedBox(width: 8),
                  _pill('TX', '#${OrbitDebugTracker.switchTransactionId}', const Color(0xFFA78BFA)),
                  const SizedBox(width: 8),
                  _pill('BOUNDARY', OrbitDebugTracker.lastBoundaryReached, const Color(0xFFFBBF24)),
                  const SizedBox(width: 8),
                  if (OrbitDebugTracker.lastSwitchException != null) ...[
                    _pill(
                      'EXCEPTION',
                      OrbitDebugTracker.failedTransactionId != null
                          ? '[TX #${OrbitDebugTracker.failedTransactionId}] ${OrbitDebugTracker.lastSwitchException!}'
                          : OrbitDebugTracker.lastSwitchException!,
                      const Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 8),
                  ],
                  _pill('SELECTED_PROFILE', OrbitDebugTracker.selectedProfileId, const Color(0xFF4ADE80)),
                  const SizedBox(width: 8),
                  _pill('COMMITTED_PROFILE', OrbitDebugTracker.committedProfileId, const Color(0xFF60A5FA)),
                  const SizedBox(width: 8),
                  _pill('WORKSPACE_PROFILE', OrbitDebugTracker.profileCapturedByWorkspace, const Color(0xFFFBBF24)),
                  const SizedBox(width: 8),
                  _pill('RAW_ROUTE', OrbitDebugTracker.rawRoute, const Color(0xFFE2E8F0)),
                  const SizedBox(width: 8),
                  _pill('RESOLVED_ROUTE', OrbitDebugTracker.resolvedRoute, const Color(0xFFE2E8F0)),
                  const SizedBox(width: 8),
                  _pill('MOUNTED_CLASS', OrbitDebugTracker.mountedWorkspaceClass, const Color(0xFFF472B6)),
                  const SizedBox(width: 8),
                  _pill('APP_REBUILDS', '${OrbitDebugTracker.orbitAppRebuildCount}', const Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  _pill('SELECTOR_CLICKS', '${OrbitDebugTracker.selectorCallbackCount}', const Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  _pill('SWITCH_HANDLERS', '${OrbitDebugTracker.switchHandlerCount}', const Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  _pill('BODY_FACTORIES', '${OrbitDebugTracker.bodyFactoryCount}', const Color(0xFF94A3B8)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFF334155), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
