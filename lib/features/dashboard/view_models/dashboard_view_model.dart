import 'package:flutter/material.dart';
import '../data/mock_dashboard_repository.dart';
import '../models/dashboard_data.dart';

/// ViewModel for the Manager Command Centre dashboard.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    this.repository = const MockDashboardRepository(),
  }) {
    _loadDashboardData();
  }

  final MockDashboardRepository repository;

  late List<KpiSummary> _kpis;
  late List<AttentionItem> _attentionItems;
  late List<PipelineStage> _pipelineStages;
  late List<UpcomingSession> _upcomingSessions;
  late List<PerformanceMetric> _performanceMetrics;
  late EfficiencyImpactData _efficiencyImpact;
  late List<GovernancePipelineStage> _governancePipeline;
  late List<MjpauApprovedHandoffItem> _mjpauApprovedHandoffItems;
  late List<SessionSchedulingItem> _sessionSchedulingItems;
  late List<ReminderStreamItem> _reminderStreams;

  String _sessionFilter = 'All';
  String _mjpauFilter = 'All';
  String _schedulingFilter = 'All';
  String? _selectedAttentionItemId;

  List<KpiSummary> get kpis => _kpis;
  List<AttentionItem> get attentionItems => _attentionItems;
  List<PipelineStage> get pipelineStages => _pipelineStages;
  int get totalCohort => _pipelineStages.fold(0, (sum, stage) => sum + stage.count);
  List<PerformanceMetric> get performanceMetrics => _performanceMetrics;
  EfficiencyImpactData get efficiencyImpact => _efficiencyImpact;
  List<GovernancePipelineStage> get governancePipeline => _governancePipeline;
  List<MjpauApprovedHandoffItem> get mjpauApprovedHandoffItems => _mjpauApprovedHandoffItems;
  List<SessionSchedulingItem> get sessionSchedulingItems => _sessionSchedulingItems;
  List<ReminderStreamItem> get reminderStreams => _reminderStreams;
  String get sessionFilter => _sessionFilter;
  String get mjpauFilter => _mjpauFilter;
  String get schedulingFilter => _schedulingFilter;
  String? get selectedAttentionItemId => _selectedAttentionItemId;

  List<UpcomingSession> get filteredUpcomingSessions {
    final candidateSessions = _upcomingSessions
        .where((s) => s.isCandidateExamination)
        .toList();
    if (_sessionFilter == 'All') {
      return candidateSessions;
    } else if (_sessionFilter == 'Proposal Defence') {
      return candidateSessions
          .where((s) => s.sessionType == 'Proposal Defence')
          .toList();
    } else if (_sessionFilter == 'Viva Voce') {
      return candidateSessions
          .where((s) => s.sessionType == 'Viva Voce')
          .toList();
    } else if (_sessionFilter == 'Action Required') {
      return candidateSessions
          .where((s) => s.readinessStatus != 'Ready')
          .toList();
    }
    return candidateSessions;
  }

  List<MjpauApprovedHandoffItem> get filteredMjpauHandoffItems {
    if (_mjpauFilter == 'All') {
      return _mjpauApprovedHandoffItems;
    } else if (_mjpauFilter == 'Unassigned') {
      return _mjpauApprovedHandoffItems
          .where((item) => item.primaryOwner == 'Unassigned')
          .toList();
    } else if (_mjpauFilter == 'Scheduling Required') {
      return _mjpauApprovedHandoffItems
          .where((item) => item.schedulingRequired)
          .toList();
    } else if (_mjpauFilter == 'Package Ready') {
      return _mjpauApprovedHandoffItems
          .where((item) => item.packageReady)
          .toList();
    } else if (_mjpauFilter == 'Overdue') {
      return _mjpauApprovedHandoffItems
          .where((item) => item.isOverdue)
          .toList();
    }
    return _mjpauApprovedHandoffItems;
  }

  List<SessionSchedulingItem> get filteredSchedulingItems {
    if (_schedulingFilter == 'All') {
      return _sessionSchedulingItems;
    } else if (_schedulingFilter == 'Action Required') {
      return _sessionSchedulingItems
          .where((item) => item.hasClash || item.schedulingStatus.contains('Rescheduling') || item.schedulingStatus.contains('Pending'))
          .toList();
    } else if (_schedulingFilter == 'Date Agreed') {
      return _sessionSchedulingItems
          .where((item) => item.schedulingStatus.contains('Agreed'))
          .toList();
    } else if (_schedulingFilter == 'Alternative Dates') {
      return _sessionSchedulingItems
          .where((item) => item.alternativeDatesReceived > 0)
          .toList();
    }
    return _sessionSchedulingItems;
  }

  void _loadDashboardData() {
    _kpis = repository.getKpiSummaries();
    _attentionItems = repository.getAttentionItems();
    _pipelineStages = repository.getCandidatePipeline();
    _upcomingSessions = repository.getUpcomingSessions();
    _performanceMetrics = repository.getPerformanceMetrics();
    _efficiencyImpact = repository.getEfficiencyImpact();
    _governancePipeline = repository.getGovernancePipeline();
    _mjpauApprovedHandoffItems = repository.getMjpauApprovedHandoffItems();
    _sessionSchedulingItems = repository.getSessionSchedulingItems();
    _reminderStreams = repository.getReminderStreams();
  }

  void setSessionFilter(String filter) {
    if (_sessionFilter != filter) {
      _sessionFilter = filter;
      notifyListeners();
    }
  }

  void setMjpauFilter(String filter) {
    if (_mjpauFilter != filter) {
      _mjpauFilter = filter;
      notifyListeners();
    }
  }

  void setSchedulingFilter(String filter) {
    if (_schedulingFilter != filter) {
      _schedulingFilter = filter;
      notifyListeners();
    }
  }

  void selectAttentionItem(String id) {
    _selectedAttentionItemId = id;
    notifyListeners();
  }

  void assignHandoffCase(String id, String primaryOwner, String backupOwner) {
    _mjpauApprovedHandoffItems = _mjpauApprovedHandoffItems.map((item) {
      if (item.id == id) {
        return item.copyWith(
          primaryOwner: primaryOwner,
          backupOwner: backupOwner,
          operationalStage: primaryOwner != 'Unassigned' ? 'Assigned for Scheduling / Release' : item.operationalStage,
        );
      }
      return item;
    }).toList();
    notifyListeners();
  }

  void assignSchedulingOwner(String id, String primaryOwner) {
    _sessionSchedulingItems = _sessionSchedulingItems.map((item) {
      if (item.id == id) {
        return item.copyWith(primaryOwner: primaryOwner);
      }
      return item;
    }).toList();
    notifyListeners();
  }

  void refreshData() {
    _loadDashboardData();
    notifyListeners();
  }
}
