import 'package:flutter/material.dart';
import '../../../shared/widgets/orbit_badge.dart';

/// Top-level KPI model for the Manager Command Centre.
class KpiSummary {
  const KpiSummary({
    required this.title,
    required this.value,
    this.subtitle,
    this.badgeLabel,
    this.badgeVariant = OrbitBadgeVariant.neutral,
    this.icon,
    this.accentColor,
    this.highlightTop = false,
  });

  final String title;
  final String value;
  final String? subtitle;
  final String? badgeLabel;
  final OrbitBadgeVariant badgeVariant;
  final IconData? icon;
  final Color? accentColor;
  final bool highlightTop;
}

/// Actionable attention item model.
class AttentionItem {
  const AttentionItem({
    required this.id,
    required this.title,
    required this.count,
    required this.badgeVariant,
    this.badgeText,
    this.icon,
    this.category,
  });

  final String id;
  final String title;
  final int count;
  final OrbitBadgeVariant badgeVariant;
  final String? badgeText;
  final IconData? icon;
  final String? category;
}

/// Candidate progression pipeline stage model.
class PipelineStage {
  const PipelineStage({
    required this.id,
    required this.title,
    required this.count,
    required this.percentage,
    required this.color,
    this.description,
  });

  final String id;
  final String title;
  final int count;
  final double percentage;
  final Color color;
  final String? description;
}

/// Upcoming PD/Viva session row model.
class UpcomingSession {
  const UpcomingSession({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.sessionType,
    required this.date,
    required this.time,
    required this.chairperson,
    required this.panelReportStatus,
    required this.panelReportVariant,
    required this.readinessStatus,
    required this.readinessVariant,
    this.primaryOwner = 'Unassigned',
    this.schedulingStatusLabel = 'Date Agreed',
    this.panelConfirmationLabel = 'Confirmed',
    this.panelConfirmationVariant = OrbitBadgeVariant.success,
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String sessionType;
  final String date;
  final String time;
  final String chairperson;
  final String panelReportStatus;
  final OrbitBadgeVariant panelReportVariant;
  final String readinessStatus;
  final OrbitBadgeVariant readinessVariant;
  final String primaryOwner;
  final String schedulingStatusLabel;
  final String panelConfirmationLabel;
  final OrbitBadgeVariant panelConfirmationVariant;

  /// True when this calendar slot represents an institutional PGC / MJPAU governance
  /// committee meeting rather than an individual doctoral candidate examination.
  bool get isGovernanceMeeting =>
      sessionType == 'PGC / MJPAU Meeting' ||
      sessionType.toLowerCase().contains('meeting') ||
      sessionType.toLowerCase().contains('pgc') ||
      sessionType.toLowerCase().contains('mjpau') ||
      candidateId.startsWith('PGC-') ||
      candidateId.startsWith('MJPAU-');

  /// True when this slot is a doctoral candidate Proposal Defence or Viva Voce examination.
  bool get isCandidateExamination =>
      !isGovernanceMeeting &&
      (sessionType == 'Proposal Defence' || sessionType == 'Viva Voce');

  UpcomingSession copyWith({
    String? id,
    String? candidateName,
    String? candidateId,
    String? programme,
    String? sessionType,
    String? date,
    String? time,
    String? chairperson,
    String? panelReportStatus,
    OrbitBadgeVariant? panelReportVariant,
    String? readinessStatus,
    OrbitBadgeVariant? readinessVariant,
    String? primaryOwner,
    String? schedulingStatusLabel,
    String? panelConfirmationLabel,
    OrbitBadgeVariant? panelConfirmationVariant,
  }) {
    return UpcomingSession(
      id: id ?? this.id,
      candidateName: candidateName ?? this.candidateName,
      candidateId: candidateId ?? this.candidateId,
      programme: programme ?? this.programme,
      sessionType: sessionType ?? this.sessionType,
      date: date ?? this.date,
      time: time ?? this.time,
      chairperson: chairperson ?? this.chairperson,
      panelReportStatus: panelReportStatus ?? this.panelReportStatus,
      panelReportVariant: panelReportVariant ?? this.panelReportVariant,
      readinessStatus: readinessStatus ?? this.readinessStatus,
      readinessVariant: readinessVariant ?? this.readinessVariant,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      schedulingStatusLabel: schedulingStatusLabel ?? this.schedulingStatusLabel,
      panelConfirmationLabel: panelConfirmationLabel ?? this.panelConfirmationLabel,
      panelConfirmationVariant: panelConfirmationVariant ?? this.panelConfirmationVariant,
    );
  }
}

/// Governance & Execution Pipeline Stage model.
class GovernancePipelineStage {
  const GovernancePipelineStage({
    required this.stageKey,
    required this.label,
    required this.count,
    required this.statusDescription,
    required this.targetRoute,
    this.badgeVariant = OrbitBadgeVariant.neutral,
    this.isM03Handoff = false,
  });

  final String stageKey;
  final String label;
  final int count;
  final String statusDescription;
  final String targetRoute;
  final OrbitBadgeVariant badgeVariant;
  final bool isM03Handoff;
}

/// Post-MJPAU Approved Operational Handoff Item model.
class MjpauApprovedHandoffItem {
  const MjpauApprovedHandoffItem({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.approvalType,
    required this.mjpauApprovalDate,
    required this.primaryOwner,
    required this.backupOwner,
    required this.operationalStage,
    required this.waitingWith,
    required this.elapsedDays,
    required this.nextAction,
    this.isOverdue = false,
    this.schedulingRequired = false,
    this.packageReady = false,
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String approvalType;
  final String mjpauApprovalDate;
  final String primaryOwner;
  final String backupOwner;
  final String operationalStage;
  final String waitingWith;
  final int elapsedDays;
  final String nextAction;
  final bool isOverdue;
  final bool schedulingRequired;
  final bool packageReady;

  MjpauApprovedHandoffItem copyWith({
    String? primaryOwner,
    String? backupOwner,
    String? operationalStage,
    String? waitingWith,
    String? nextAction,
  }) {
    return MjpauApprovedHandoffItem(
      id: id,
      candidateName: candidateName,
      candidateId: candidateId,
      programme: programme,
      faculty: faculty,
      approvalType: approvalType,
      mjpauApprovalDate: mjpauApprovalDate,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      backupOwner: backupOwner ?? this.backupOwner,
      operationalStage: operationalStage ?? this.operationalStage,
      waitingWith: waitingWith ?? this.waitingWith,
      elapsedDays: elapsedDays,
      nextAction: nextAction ?? this.nextAction,
      isOverdue: isOverdue,
      schedulingRequired: schedulingRequired,
      packageReady: packageReady,
    );
  }
}

/// Session Scheduling & Appointment Readiness Item model (FLM-001 / DEC-404).
class SessionSchedulingItem {
  const SessionSchedulingItem({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.sessionType,
    required this.programme,
    required this.primaryOwner,
    required this.schedulingStatus,
    required this.schedulingStatusVariant,
    this.tentativeDate,
    this.hasClash = false,
    this.clashDetails,
    this.alternativeDatesReceived = 0,
    this.appointmentPackageReleased = false,
    this.acceptanceStatus = 'Not Released',
    this.acceptanceStatusVariant = OrbitBadgeVariant.neutral,
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String sessionType;
  final String programme;
  final String primaryOwner;
  final String schedulingStatus;
  final OrbitBadgeVariant schedulingStatusVariant;
  final String? tentativeDate;
  final bool hasClash;
  final String? clashDetails;
  final int alternativeDatesReceived;
  final bool appointmentPackageReleased;
  final String acceptanceStatus;
  final OrbitBadgeVariant acceptanceStatusVariant;

  SessionSchedulingItem copyWith({
    String? primaryOwner,
    String? schedulingStatus,
    OrbitBadgeVariant? schedulingStatusVariant,
    String? tentativeDate,
    bool? hasClash,
    String? clashDetails,
    bool? appointmentPackageReleased,
    String? acceptanceStatus,
    OrbitBadgeVariant? acceptanceStatusVariant,
  }) {
    return SessionSchedulingItem(
      id: id,
      candidateName: candidateName,
      candidateId: candidateId,
      sessionType: sessionType,
      programme: programme,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      schedulingStatus: schedulingStatus ?? this.schedulingStatus,
      schedulingStatusVariant: schedulingStatusVariant ?? this.schedulingStatusVariant,
      tentativeDate: tentativeDate ?? this.tentativeDate,
      hasClash: hasClash ?? this.hasClash,
      clashDetails: clashDetails ?? this.clashDetails,
      alternativeDatesReceived: alternativeDatesReceived,
      appointmentPackageReleased: appointmentPackageReleased ?? this.appointmentPackageReleased,
      acceptanceStatus: acceptanceStatus ?? this.acceptanceStatus,
      acceptanceStatusVariant: acceptanceStatusVariant ?? this.acceptanceStatusVariant,
    );
  }
}

/// Automated Reminder & Escalation Stream item model.
class ReminderStreamItem {
  const ReminderStreamItem({
    required this.id,
    required this.streamTitle,
    required this.activeCount,
    required this.nextDueText,
    required this.statusLabel,
    required this.statusVariant,
    this.escalationsCount = 0,
    this.requiresManualIntervention = false,
  });

  final String id;
  final String streamTitle;
  final int activeCount;
  final String nextDueText;
  final String statusLabel;
  final OrbitBadgeVariant statusVariant;
  final int escalationsCount;
  final bool requiresManualIntervention;
}

/// Performance snapshot metric model.
class PerformanceMetric {
  const PerformanceMetric({
    required this.title,
    required this.value,
    required this.benchmark,
    required this.progress,
    required this.statusLabel,
    required this.variant,
    this.icon,
  });

  final String title;
  final String value;
  final String benchmark;
  final double progress; // 0.0 to 1.0
  final String statusLabel;
  final OrbitBadgeVariant variant;
  final IconData? icon;
}

/// Efficiency and ORBIT ROI impact preview data.
class EfficiencyImpactData {
  const EfficiencyImpactData({
    required this.adminHoursReleased,
    required this.estimatedLabourValue,
    required this.orbitRoi,
    required this.disclaimer,
  });

  final String adminHoursReleased;
  final String estimatedLabourValue;
  final String orbitRoi;
  final String disclaimer;
}
