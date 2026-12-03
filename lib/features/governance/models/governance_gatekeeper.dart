import 'governance_models.dart';

/// Result of application-specific data completeness validation.
class GovernanceValidationResult {
  const GovernanceValidationResult({
    this.blockers = const [],
    this.warnings = const [],
  });

  final List<String> blockers;
  final List<String> warnings;

  bool get isValid => blockers.isEmpty;
  bool get isComplete => isValid;
  bool get hasBlockers => blockers.isNotEmpty;
  bool get hasWarnings => warnings.isNotEmpty;

  static const GovernanceValidationResult valid = GovernanceValidationResult();
}

/// Result of a state transition guard evaluation.
class TransitionGuardResult {
  const TransitionGuardResult({
    required this.isAllowed,
    this.reason,
    this.blockers = const [],
  });

  final bool isAllowed;
  final String? reason;
  final List<String> blockers;

  static const TransitionGuardResult allowed = TransitionGuardResult(isAllowed: true);

  factory TransitionGuardResult.blocked(String reason, [List<String> blockers = const []]) {
    return TransitionGuardResult(
      isAllowed: false,
      reason: reason,
      blockers: blockers,
    );
  }
}

/// Single Authoritative Governance State Machine and Gatekeeper for ORBIT.
///
/// Enforces:
/// 1. Application-aware data completeness gates (PGR01, PGR02, PGR12-1, PGR12-2)
/// 2. Program Director & OUMGC Verification gates
/// 3. Idempotent PGC Staging & Single Circulation gates
/// 4. PGC Deliberation & Decision gates
/// 5. MJPAU Intake, Preparation, Submission, Decision, Minutes Confirmation, and Operational Handoff gates
/// 6. Prevention of any illegal direct state jumps (e.g. bypassing minutes to reach Operational Handoff)
class GovernanceGatekeeper {
  /// Validates application-specific mandatory governance dataset according to application type.
  static GovernanceValidationResult validateApplicationCompleteness(GovernanceCase c) {
    // Grandfathered historical legacy cases bypass modern completeness gates
    if (c.isGrandfatheredLegacyCase) {
      return GovernanceValidationResult.valid;
    }

    final blockers = <String>[];
    final warnings = <String>[];

    // Core Governance Gate: Program Director Endorsement
    if (!c.isPdEndorsed) {
      blockers.add('Program Director endorsement not completed');
    }

    // Candidate / Programme Identity Check
    if (c.candidateName.trim().isEmpty || c.candidateId.trim().isEmpty || c.programme.trim().isEmpty) {
      blockers.add('Candidate identity or programme data incomplete');
    }

    // Phase 1 Governance Scope: Only Doctoral-level programmes are eligible for the PGC/MJPAU lifecycle
    if (!c.isDoctoral) {
      blockers.add(
        'Phase 1 Governance Scope: Only Doctoral-level programmes are eligible for the PGC/MJPAU governance lifecycle (${c.programmeLevel.label} programmes not supported).',
      );
    }

    // Research Title Check
    if (c.paper.activeTitle.trim().isEmpty) {
      blockers.add('Research title is missing');
    }

    final appType = c.applicationType.toUpperCase();

    // ------------------------------------------------------------------------
    // PGR12-1 — Proposal Defence
    // ------------------------------------------------------------------------
    if (appType.contains('PGR12-1') || appType.contains('PROPOSAL DEFENCE')) {
      // 1. Supervisory record/context
      final hasSupervisors = c.paper.supervisors.isNotEmpty ||
          (c.candidateProposedSupervisors != null && c.candidateProposedSupervisors!.isNotEmpty);
      if (!hasSupervisors) {
        blockers.add('Supervisory record not linked');
      }

      // 2. Proposed PD Assessor Panel Nominees
      final activeNominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final poolNominees = c.paper.assessorProposalPool.where((n) => !n.isNotApplicable).toList();
      final trackingMembers = c.panelTracking?.members ?? [];
      final allAssessors = [...activeNominees, ...poolNominees];
      final hasAssessorNominees = allAssessors.isNotEmpty || trackingMembers.isNotEmpty;

      if (!hasAssessorNominees) {
        blockers.add('Proposed assessor panel not recorded');
      } else if (allAssessors.isNotEmpty) {
        final progUpper = c.programmeShortForm.toUpperCase();
        final isPhd = progUpper.contains('PHD') || c.programme.toUpperCase().contains('PHILOSOPHY');
        final isDoctoral = progUpper == 'DBA' || progUpper == 'EDD' || progUpper == 'DN' ||
            progUpper.contains('DBA') || progUpper.contains('EDD') || progUpper.contains('DN');
        final extCount = allAssessors.where((a) => a.isExternal).length;

        if (isPhd && extCount < 3) {
          blockers.add('PhD programmes require at least 3 proposed external assessors from supervisor (current: $extCount)');
        } else if (isDoctoral && extCount < 2) {
          blockers.add('Doctoral programmes (EdD, DN, DBA) require at least 2 proposed external assessors from supervisor (current: $extCount)');
        }

        final hasExternal = allAssessors.any((a) => a.isExternal);
        final hasInternal = allAssessors.any((a) => !a.isExternal);
        if (!hasExternal) {
          warnings.add('External assessor nominee not yet recorded');
        }
        if (!hasInternal) {
          warnings.add('Internal assessor nominee not yet recorded');
        }
      }

      // 3. Faculty recommendation
      if (c.paper.facultyRecommendation.trim().isEmpty) {
        warnings.add('Faculty recommendation note is not recorded');
      }

      // 4. Administrative data
      if (c.paper.administrativeVerification.trim().isEmpty) {
        warnings.add('Administrative verification note is not recorded');
      }
    }
    // ------------------------------------------------------------------------
    // PGR12-2 — Viva Voce
    // ------------------------------------------------------------------------
    else if (appType.contains('PGR12-2') || appType.contains('VIVA VOCE') || appType.contains('VIVA')) {
      // 1. Supervisory context
      final hasSupervisors = c.paper.supervisors.isNotEmpty ||
          (c.candidateProposedSupervisors != null && c.candidateProposedSupervisors!.isNotEmpty);
      if (!hasSupervisors) {
        blockers.add('Supervisory record not linked');
      }

      // 2. Proposed Viva Examiner Panel Nominees
      final activeNominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final trackingMembers = c.panelTracking?.members ?? [];
      final hasExaminerNominees = activeNominees.isNotEmpty || trackingMembers.isNotEmpty;

      if (!hasExaminerNominees) {
        blockers.add('Proposed Viva examiner panel not recorded');
      } else if (activeNominees.isNotEmpty) {
        final hasExternal = activeNominees.any((e) => e.isExternal);
        final hasInternal = activeNominees.any((e) => !e.isExternal);
        if (!hasExternal) {
          warnings.add('External examiner nominee not yet recorded');
        }
        if (!hasInternal) {
          warnings.add('Internal examiner nominee not yet recorded');
        }
      }

      // 3. Faculty recommendation
      if (c.paper.facultyRecommendation.trim().isEmpty) {
        warnings.add('Faculty recommendation note is not recorded');
      }
    }
    // ------------------------------------------------------------------------
    // PGR01 — Supervisor Nomination
    // ------------------------------------------------------------------------
    else if (appType.contains('PGR01') || appType.contains('SUPERVISOR NOMINATION')) {
      final hasSupervisors = c.paper.supervisors.isNotEmpty ||
          (c.candidateProposedSupervisors != null && c.candidateProposedSupervisors!.isNotEmpty);
      if (!hasSupervisors) {
        blockers.add('Nominated supervisor(s) not recorded');
      }
    }
    // ------------------------------------------------------------------------
    // PGR02 — Supervisor Change
    // ------------------------------------------------------------------------
    else if (appType.contains('PGR02') || appType.contains('CHANGE OF SUPERVISOR')) {
      final hasPrevious = (c.previousSupervisor != null && c.previousSupervisor!.trim().isNotEmpty) ||
          (c.paper.previousSupervisor != null && c.paper.previousSupervisor!.trim().isNotEmpty);
      if (!hasPrevious) {
        blockers.add('Current supervisory record not recorded');
      }

      final hasReplacement = c.paper.supervisors.isNotEmpty ||
          (c.candidateProposedSupervisors != null && c.candidateProposedSupervisors!.isNotEmpty);
      if (!hasReplacement) {
        blockers.add('Proposed replacement supervisor(s) not recorded');
      }

      final hasJustification = c.paper.academicJustification.trim().isNotEmpty ||
          (c.paper.titleAmendmentJustification?.trim().isNotEmpty == true);
      if (!hasJustification) {
        blockers.add('Academic justification for supervisor change missing');
      }
    }

    return GovernanceValidationResult(
      blockers: blockers,
      warnings: warnings,
    );
  }

  /// Evaluates whether a case can perform a transition to [targetStage].
  static TransitionGuardResult canTransition(
    GovernanceCase c,
    GovernanceStage targetStage, {
    Map<String, dynamic>? context,
  }) {
    final currentStage = c.stage;

    // Hard Gate: PGC Scheduled is never allowed for unverified modern cases
    if (targetStage == GovernanceStage.pgcScheduled && !c.isGrandfatheredLegacyCase) {
      if (!c.isPdEndorsed) {
        return TransitionGuardResult.blocked(
          'Program Director Gate: Case cannot be staged without Program Director Endorsement.',
          ['Program Director endorsement missing'],
        );
      }
      if (!c.isOumgcVerified || !c.isReadyForPgcStaging) {
        return TransitionGuardResult.blocked(
          'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
          ['OUMGC verification must be completed'],
        );
      }
    }

    if (targetStage == GovernanceStage.readyForPgc && !c.isGrandfatheredLegacyCase) {
      if (!c.isPdEndorsed) {
        return TransitionGuardResult.blocked(
          'Program Director Gate: Case cannot enter Ready for PGC without Program Director Endorsement.',
          ['Program Director endorsement missing'],
        );
      }
      if (!c.isOumgcVerified) {
        return TransitionGuardResult.blocked(
          'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
          ['OUMGC verification must be completed'],
        );
      }
    }

    // Idempotent self-transition is generally allowed
    if (currentStage == targetStage) {
      return TransitionGuardResult.allowed;
    }

    switch (targetStage) {
      // ----------------------------------------------------------------------
      // Stage: Ready for PGC (OUMGC Verification passed -> Ready for Staging)
      // ----------------------------------------------------------------------
      case GovernanceStage.readyForPgc:
        if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
        if (!c.isPdEndorsed) {
          return TransitionGuardResult.blocked(
            'Program Director Gate: Case cannot enter Ready for PGC without Program Director Endorsement.',
            ['Program Director endorsement missing'],
          );
        }
        if (!c.isOumgcVerified) {
          return TransitionGuardResult.blocked(
            'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
            ['OUMGC verification missing'],
          );
        }
        final validation = validateApplicationCompleteness(c);
        if (!validation.isValid) {
          return TransitionGuardResult.blocked(
            'Application Incomplete Gate: Cannot mark Ready for PGC due to missing mandatory governance data.',
            validation.blockers,
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: PGC Scheduled (Staged in PGC Cycle / Pre-Read / Circulated)
      // ----------------------------------------------------------------------
      case GovernanceStage.pgcScheduled:
        if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
        if (!c.isPdEndorsed || !c.isOumgcVerified || !c.isReadyForPgcStaging) {
          return TransitionGuardResult.blocked(
            'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
            ['OUMGC verification must be completed'],
          );
        }
        final validation = validateApplicationCompleteness(c);
        if (!validation.isValid) {
          return TransitionGuardResult.blocked(
            'Completeness Gate: Case cannot be staged into PGC Cycle because mandatory data is missing.',
            validation.blockers,
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: PGC Decision Pending (Deliberation active)
      // ----------------------------------------------------------------------
      case GovernanceStage.pgcDecisionPending:
        if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
        if (!c.canEnterPgcDeliberation && !c.isReadyForPgcStaging) {
          return TransitionGuardResult.blocked(
            'Deliberation Entry Gate: Upstream gates (PD Endorsement & OUMGC Verification) must be cleared.',
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: Ready for MJPAU (Intake Gateway)
      // ----------------------------------------------------------------------
      case GovernanceStage.readyForMjpau:
        if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
        if (!c.isReadyForMjpau && c.pgcOutcome == PgcDeliberationOutcome.pending) {
          return TransitionGuardResult.blocked(
            'PGC Decision Gate: Case cannot become Ready for MJPAU without a formal recorded PGC decision.',
            ['Formal PGC decision not recorded'],
          );
        }
        if (c.pgcOutcome == PgcDeliberationOutcome.tidakDiperakukan ||
            c.pgcOutcome == PgcDeliberationOutcome.ditangguhkan) {
          return TransitionGuardResult.blocked(
            'PGC Outcome Gate: Rejected or deferred PGC outcome cannot progress to Ready for MJPAU.',
            ['PGC outcome is not supportive'],
          );
        }
        if (c.pgcOutcome == PgcDeliberationOutcome.diperakukanDenganPindaan && !c.isAmendmentVerified) {
          return TransitionGuardResult.blocked(
            'Amendment Clearance Gate: Conditional PGC recommendation requires verified amendment before Ready for MJPAU.',
            ['PGC amendment verification pending'],
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: MJPAU Scheduled (Paper Preparation)
      // ----------------------------------------------------------------------
      case GovernanceStage.mjpauScheduled:
        if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
        if (!c.isReadyForMjpau && currentStage != GovernanceStage.readyForMjpau) {
          return TransitionGuardResult.blocked(
            'MJPAU Entry Gate: Case must have completed formal PGC recommendation before entering MJPAU Paper Preparation.',
            ['PGC endorsement not confirmed'],
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: MJPAU Decision Pending (Submitted to Secretariat / In Agenda)
      // ----------------------------------------------------------------------
      case GovernanceStage.mjpauDecisionPending:
        if (currentStage != GovernanceStage.mjpauScheduled &&
            currentStage != GovernanceStage.readyForMjpau) {
          return TransitionGuardResult.blocked(
            'MJPAU Submission Gate: Case must be in MJPAU cycle before submitting for decision.',
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: MJPAU Approved — Awaiting Execution (Operational Handoff)
      // ----------------------------------------------------------------------
      case GovernanceStage.mjpauApprovedAwaitingExecution:
        // ABSOLUTE RULE: Requires confirmed minutes and valid decision for ALL cases
        final hasMinutes = c.mjpauMinutesRecord != null ||
            (context?['hasMinutes'] == true) ||
            (context?['isMinutesConfirmed'] == true);
        final hasDecision = c.mjpauDecisionSnapshot != null ||
            (context?['hasMjpauDecision'] == true) ||
            (context?['hasMinutes'] == true);
        final outcome = context?['mjpauOutcome'] as String? ??
            context?['officialDecision'] as String? ??
            c.mjpauMinutesRecord?.decisionOutcome ??
            c.mjpauDecisionSnapshot?.decision ??
            '';

        final outcomeLower = outcome.toLowerCase();
        final isRejected = outcomeLower.contains('tidak') ||
            outcomeLower.contains('tolak') ||
            outcomeLower.contains('reject');
        final isDeferred = !isRejected && (outcomeLower.contains('tangguh') || outcomeLower.contains('defer'));
        final isApprovedOrConditional = !isRejected && !isDeferred &&
            (outcomeLower.contains('lulus') ||
                outcomeLower.contains('approved') ||
                outcomeLower.contains('peraku') ||
                outcomeLower.contains('syarat') ||
                outcomeLower.contains('conditional'));

        if (!hasMinutes) {
          return TransitionGuardResult.blocked(
            'Absolute Operational Handoff Gate: Operational Handoff cannot be created until Official MJPAU Minutes are Confirmed.',
            ['Official MJPAU minutes not confirmed'],
          );
        }
        if (!hasDecision && !hasMinutes) {
          return TransitionGuardResult.blocked(
            'Absolute Operational Handoff Gate: No formal MJPAU decision record found.',
            ['MJPAU decision record missing'],
          );
        }
        if (!isApprovedOrConditional && outcome.isNotEmpty) {
          return TransitionGuardResult.blocked(
            'Operational Handoff Gate: Non-approved MJPAU outcome cannot enter Operational Handoff.',
            ['MJPAU outcome is not approved'],
          );
        }
        return TransitionGuardResult.allowed;

      // ----------------------------------------------------------------------
      // Stage: MJPAU Deferred Remediation
      // ----------------------------------------------------------------------
      case GovernanceStage.mjpauDeferredRemediation:
        return TransitionGuardResult.allowed;
    }
  }

  /// Evaluates OUMGC Verification eligibility.
  static TransitionGuardResult canVerifyApplication(GovernanceCase c) {
    if (!c.isPdEndorsed) {
      return TransitionGuardResult.blocked(
        'Program Director endorsement not completed',
        ['Program Director endorsement not completed'],
      );
    }
    final validation = validateApplicationCompleteness(c);
    if (!validation.isValid) {
      return TransitionGuardResult.blocked(
        'APPLICATION INCOMPLETE: ${validation.blockers.join(", ")}',
        validation.blockers,
      );
    }
    return TransitionGuardResult.allowed;
  }

  /// Evaluates PGC cycle staging eligibility.
  static TransitionGuardResult canStageForPgc(GovernanceCase c) {
    if (c.isGrandfatheredLegacyCase) return TransitionGuardResult.allowed;
    if (!c.isReadyForPgcStaging || !c.isOumgcVerified) {
      return TransitionGuardResult.blocked(
        'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
        ['OUMGC verification must be completed'],
      );
    }
    final validation = validateApplicationCompleteness(c);
    if (!validation.isValid) {
      return TransitionGuardResult.blocked(
        'APPLICATION INCOMPLETE: ${validation.blockers.join(", ")}',
        validation.blockers,
      );
    }
    return TransitionGuardResult.allowed;
  }

  /// Quick check for Circular Resolution circulation.
  static bool canCirculateCase(GovernanceCase c) {
    if (!canStageForPgc(c).isAllowed) return false;
    // Already circulated or open circular resolution cases cannot be circulated again
    if (c.paper.publicationState == 'Circular Resolution Open' ||
        c.paper.publicationState == 'Published for Circular Resolution' ||
        c.paper.publicationState == 'Circulated' ||
        c.circularResolution != null) {
      return false;
    }
    return true;
  }

  /// Quick check for MJPAU cycle selection enablement.
  static bool canAddSelectedToMjpau(GovernanceCase c) {
    return c.canEnterMjpau && c.isEligibleForMjpauGateway;
  }
}
