import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../config/institution_config.dart';
import '../shared_storage/shared_storage.dart';

/// Notification model representing a persona-scoped institutional notification in ORBIT.
class OrbitNotificationItem {
  const OrbitNotificationItem({
    required this.id,
    required this.personaId,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.routeOrAction,
    this.destinationRoute,
    this.subTab,
    this.targetEntityId,
    this.requiredRole,
    this.isStale = false,
  });

  final String id;
  final String personaId;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isRead;
  final String? routeOrAction;
  final String? destinationRoute;
  final String? subTab;
  final String? targetEntityId;
  final String? requiredRole;
  final bool isStale;

  /// Resolves the canonical destination route with sub-tab and entity binding query parameters.
  String? get effectiveDestination {
    if (isStale) return null;
    final base = destinationRoute ?? routeOrAction;
    if (base == null || base.isEmpty) return null;

    var cleanBase = base.startsWith('#/')
        ? base.substring(2)
        : (base.startsWith('/') ? base.substring(1) : base);

    final params = <String>[];
    if (subTab != null && subTab!.isNotEmpty && !cleanBase.contains('tab=')) {
      params.add('tab=$subTab');
    }
    if (targetEntityId != null && targetEntityId!.isNotEmpty) {
      if (cleanBase.contains('candidate') || cleanBase.contains('supervis')) {
        if (!cleanBase.contains('candidate=')) {
          params.add('candidate=$targetEntityId');
        }
      } else if (cleanBase.contains('app') ||
          cleanBase.contains('pd') ||
          cleanBase.contains('programme_director') ||
          cleanBase.contains('assessor')) {
        if (!cleanBase.contains('app=')) {
          params.add('app=$targetEntityId');
        }
      } else if (!cleanBase.contains('id=')) {
        params.add('id=$targetEntityId');
      }
    }

    if (params.isNotEmpty) {
      final sep = cleanBase.contains('?') ? '&' : '?';
      return '$cleanBase$sep${params.join('&')}';
    }
    return cleanBase;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'personaId': personaId,
        'title': title,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
        'routeOrAction': routeOrAction,
        'destinationRoute': destinationRoute,
        'subTab': subTab,
        'targetEntityId': targetEntityId,
        'requiredRole': requiredRole,
        'isStale': isStale,
      };

  factory OrbitNotificationItem.fromJson(Map<String, dynamic> json) => OrbitNotificationItem(
        id: json['id'] as String,
        personaId: json['personaId'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        isRead: json['isRead'] as bool? ?? false,
        routeOrAction: json['routeOrAction'] as String?,
        destinationRoute: json['destinationRoute'] as String?,
        subTab: json['subTab'] as String?,
        targetEntityId: json['targetEntityId'] as String?,
        requiredRole: json['requiredRole'] as String?,
        isStale: json['isStale'] as bool? ?? false,
      );

  OrbitNotificationItem copyWith({
    String? id,
    String? personaId,
    String? title,
    String? message,
    DateTime? timestamp,
    bool? isRead,
    String? routeOrAction,
    String? destinationRoute,
    String? subTab,
    String? targetEntityId,
    String? requiredRole,
    bool? isStale,
  }) {
    return OrbitNotificationItem(
      id: id ?? this.id,
      personaId: personaId ?? this.personaId,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      routeOrAction: routeOrAction ?? this.routeOrAction,
      destinationRoute: destinationRoute ?? this.destinationRoute,
      subTab: subTab ?? this.subTab,
      targetEntityId: targetEntityId ?? this.targetEntityId,
      requiredRole: requiredRole ?? this.requiredRole,
      isStale: isStale ?? this.isStale,
    );
  }
}

/// Service managing scoped notifications for active ORBIT identities.
class OrbitNotificationService extends ChangeNotifier {
  OrbitNotificationService._() {
    _initDefaults();
  }

  static final OrbitNotificationService instance = OrbitNotificationService._();
  static const String _kStorageKey = 'orbit_notifications_by_persona_v1';

  final Map<String, List<OrbitNotificationItem>> _notificationsByPersona = {};

  static String generateDeterministicKey({
    required String applicationId,
    required String eventType,
    int revision = 1,
  }) => 'NOTIF-$applicationId-$eventType-R$revision';

  static String _extractEventKey(OrbitNotificationItem item) {
    if (item.id.startsWith('NOTIF-') && item.id.contains('-R')) {
      return item.id;
    }
    final entity = item.targetEntityId ?? '';
    final titleNorm = item.title.trim().toLowerCase();
    return '${item.personaId}_${entity}_$titleNorm';
  }

  void _ensureLoaded() {
    final storedJson = SharedStorageService.getString(_kStorageKey);
    if (storedJson == null || storedJson.isEmpty) return;
    try {
      final decoded = jsonDecode(storedJson) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final persona = canonicalizePersonaId(entry.key);
        final list = _notificationsByPersona.putIfAbsent(persona, () => []);
        final storedItems = (entry.value as List)
            .map((item) => OrbitNotificationItem.fromJson(item as Map<String, dynamic>))
            .toList();
        for (final storedItem in storedItems) {
          final eventKey = _extractEventKey(storedItem);
          final idx = list.indexWhere((n) => n.id == storedItem.id || _extractEventKey(n) == eventKey);
          if (idx != -1) {
            list[idx] = storedItem;
          } else {
            list.add(storedItem);
          }
        }
      }
      _deduplicateAll();
    } catch (e) {
      debugPrint('Failed to load stored notifications: $e');
    }
  }

  void _deduplicateAll() {
    for (final key in _notificationsByPersona.keys) {
      final list = _notificationsByPersona[key]!;
      final seenKeys = <String>{};
      final deduped = <OrbitNotificationItem>[];
      for (final item in list) {
        final evKey = _extractEventKey(item);
        if (!seenKeys.contains(evKey)) {
          seenKeys.add(evKey);
          deduped.add(item);
        }
      }
      _notificationsByPersona[key] = deduped;
    }
  }

  void _saveToStorage() {
    try {
      final map = <String, dynamic>{};
      for (final entry in _notificationsByPersona.entries) {
        map[entry.key] = entry.value.map((n) => n.toJson()).toList();
      }
      SharedStorageService.setString(_kStorageKey, jsonEncode(map));
    } catch (e) {
      debugPrint('Failed to save notifications to storage: $e');
    }
  }

  static String canonicalizePersonaId(String id) {
    final clean = id.trim().toLowerCase();
    if (clean == 'supervisor_hamzah' ||
        clean == 'acad-hamzah-ibrahim' ||
        clean == 'assessor_examiner_hamzah' ||
        clean == 'acad-01' ||
        clean.contains('hamzah')) {
      return 'ACAD-HAMZAH-IBRAHIM';
    }
    if (clean == 'co_supervisor_noraini' ||
        clean == 'acad-noraini-ahmad' ||
        clean == 'acad-02' ||
        clean.contains('noraini')) {
      return 'ACAD-NORAINI-AHMAD';
    }
    if (clean == 'pd_david_wong' ||
        clean == 'acad-david-wong' ||
        clean == 'acad-07' ||
        clean.contains('david wong') ||
        clean.contains('david_wong')) {
      return 'ACAD-DAVID-WONG';
    }
    if (clean == 'pd_faridah' ||
        clean == 'acad-faridah-hassan' ||
        (clean.contains('faridah') && clean.contains('hassan'))) {
      return 'ACAD-FARIDAH-HASSAN';
    }
    if (clean == 'pd_hazalina_fca' ||
        clean == 'acad-hazalina-hashim' ||
        clean.contains('hazalina')) {
      return 'ACAD-HAZALINA-HASHIM';
    }
    if (clean == 'pd_harvinder' ||
        clean == 'acad-harvinder-kaur' ||
        clean == 'harvinder kaur' ||
        (clean.contains('harvinder') && clean.contains('kaur'))) {
      return 'ACAD-HARVINDER-KAUR';
    }
    if (clean == 'acad-harvinder-singh' || clean.contains('harvinder singh')) {
      return 'ACAD-HARVINDER-SINGH'; // Explicit rejection: does not resolve to Harvinder Kaur
    }
    if (clean == 'supervisor_siti_rahmah' ||
        clean == 'acad-siti-rahmah' ||
        clean.contains('siti rahmah') ||
        clean.contains('siti_rahmah')) {
      return 'ACAD-SITI-RAHMAH';
    }
    if (clean == 'supervisor_ismail_zakaria' ||
        clean == 'acad-ismail-zakaria' ||
        clean.contains('ismail bin zakaria') ||
        clean.contains('ismail zakaria') ||
        clean.contains('ismail_zakaria')) {
      return 'ACAD-ISMAIL-ZAKARIA';
    }
    if (clean == 'supervisor_ahmad_zaidi' ||
        clean == 'acad-ahmad-zaidi' ||
        clean.contains('ahmad zaidi') ||
        clean.contains('ahmad_zaidi')) {
      return 'ACAD-AHMAD-ZAIDI';
    }
    if (clean == 'officer_munira' ||
        clean == 'officer_a' ||
        clean.contains('munira')) {
      return 'officer_munira';
    }
    if (clean == 'officer_azrul' ||
        clean == 'officer_b' ||
        clean.contains('azrul')) {
      return 'officer_azrul';
    }
    if (clean == 'officer_siti_aminah_temp' ||
        clean == 'officer_c' ||
        clean == 'officer_d' ||
        clean.contains('siti aminah')) {
      return 'officer_siti_aminah_temp';
    }
    if (clean == 'candidate_ahmad' ||
        clean == 'cgs-2023-8819' ||
        clean.contains('ahmad') ||
        clean.contains('razak')) {
      return 'candidate_ahmad';
    }
    if (clean == 'candidate_aisyah' ||
        clean == 'cgs-2024-9102' ||
        clean.contains('aisyah')) {
      return 'candidate_aisyah';
    }
    if (clean == 'candidate_siti_hajar' ||
        clean == 'cgs-2022-7712' ||
        clean.contains('siti hajar') ||
        clean.contains('siti_hajar')) {
      return 'candidate_siti_hajar';
    }
    if (clean == 'assessor_mutalib' ||
        clean == 'acad-abdul-mutalib' ||
        (clean.contains('abdul') && clean.contains('mutalib'))) {
      return 'ACAD-ABDUL-MUTALIB';
    }
    if (clean == 'candidate_sazrin' ||
        clean == 'cgs-2026-prop' ||
        clean == 'cand-sazrin-mohd' ||
        clean.contains('sazrin')) {
      return 'candidate_sazrin';
    }
    if (clean == 'supervisor_ahmad_zaidi' ||
        clean == 'acad-ahmad-zaidi' ||
        clean.contains('ahmad zaidi') ||
        clean.contains('ahmad_zaidi')) {
      return 'ACAD-AHMAD-ZAIDI';
    }
    if (clean == 'pd_nusrah' ||
        clean == 'acad-nusrah-samat' ||
        clean.contains('nusrah')) {
      return 'ACAD-NUSRAH-SAMAT';
    }
    if (clean == 'assessor_zabeda' ||
        clean == 'acad-ext-zabeda' ||
        clean.contains('zabeda')) {
      return 'ACAD-EXT-ZABEDA';
    }
    if (clean == 'manager' ||
        clean == 'prototype manager' ||
        clean == 'oumgc manager' ||
        clean.contains('manager')) {
      return 'manager';
    }
    return id.trim();
  }

  void _initDefaults() {
    // Strictly scoped notifications for existing identities with active workflows
    _notificationsByPersona[canonicalizePersonaId('supervisor_hamzah')] = [
      OrbitNotificationItem(
        id: 'NOTIF-H1',
        personaId: 'ACAD-HAMZAH-IBRAHIM',
        title: 'PGR09-2 Nomination Pending Verification',
        message: 'Assessor nomination dossier for Ahmad Razak is awaiting supervisor verification.',
        timestamp: DateTime(2026, 10, 8, 9, 30),
        isRead: false,
        destinationRoute: 'supervision',
        subTab: 'pgr09_2',
        targetEntityId: 'CGS-2023-8819',
        requiredRole: 'supervisor',
      ),
      OrbitNotificationItem(
        id: 'NOTIF-H2',
        personaId: 'ACAD-HAMZAH-IBRAHIM',
        title: 'Honorarium Voucher Certified',
        message: 'Honorarium voucher HON-2026-0881 for doctoral assessment has been certified by Finance.',
        timestamp: DateTime(2026, 10, 6, 14, 15),
        isRead: true,
        destinationRoute: 'honorarium_payments',
        targetEntityId: 'HON-2026-0881',
        requiredRole: 'supervisor',
      ),
    ];

    _notificationsByPersona[canonicalizePersonaId('pd_harvinder')] = [
      OrbitNotificationItem(
        id: 'NOTIF-HK1',
        personaId: 'ACAD-HARVINDER-KAUR',
        title: 'Supervisory Appointment Review',
        message: 'Appointment proposal for PhD (Education) candidates submitted for Programme Director review.',
        timestamp: DateTime(2026, 10, 7, 11, 0),
        isRead: false,
        destinationRoute: 'programme_director',
        subTab: 'appointments',
        targetEntityId: 'APP-2026-EDU-01',
        requiredRole: 'programme_director',
      ),
    ];

    _notificationsByPersona['candidate_ahmad'] = [
      OrbitNotificationItem(
        id: 'NOTIF-AR1',
        personaId: 'candidate_ahmad',
        title: 'Supervisor Nomination Endorsed',
        message: 'Prof. Dr. Hamzah Ibrahim proposed as Main Supervisor. Awaiting PGC Committee endorsement.',
        timestamp: DateTime(2026, 10, 5, 10, 0),
        isRead: false,
        destinationRoute: 'candidate_supervision',
        targetEntityId: 'CGS-2023-8819',
        requiredRole: 'candidate',
      ),
    ];

    _notificationsByPersona['candidate_aisyah'] = [
      OrbitNotificationItem(
        id: 'NOTIF-NA1',
        personaId: 'candidate_aisyah',
        title: 'PGR01 Supervisor Nomination Required',
        message: 'You are in the Pre-Research stage. Browse the academic directory and submit your PGR01 supervisor nomination.',
        timestamp: DateTime(2026, 10, 5, 9, 0),
        isRead: false,
        destinationRoute: 'candidate_supervision',
        targetEntityId: 'CGS-2024-9102',
        requiredRole: 'candidate',
      ),
    ];

    _notificationsByPersona['candidate_siti_hajar'] = [
      OrbitNotificationItem(
        id: 'NOTIF-SH1',
        personaId: 'candidate_siti_hajar',
        title: 'PGR12-2 Thesis Stage Milestone',
        message: 'Notice of Intention to Submit Dissertation recorded for Faculty review.',
        timestamp: DateTime(2026, 10, 4, 16, 20),
        isRead: true,
        destinationRoute: 'candidate_portal',
        targetEntityId: 'CGS-2022-7712',
        requiredRole: 'candidate',
      ),
    ];
    _notificationsByPersona[canonicalizePersonaId('assessor_zabeda')] = [
      OrbitNotificationItem(
        id: 'NOTIF-NOMINATION-ZABEDA-SAZRIN',
        personaId: 'ACAD-EXT-ZABEDA',
        title: 'External Assessor Nomination Submitted — Pending PGC/MJPAU Approval',
        message:
            'Candidate Sazrin bin Mohd (APP-2026-SAZRIN-PGR12-1) has nominated Assoc. Prof. Dr. Zabeda Abdul Hamid as nominated external assessor. Current status: Pending PGC/MJPAU Approval.',
        timestamp: DateTime(2026, 10, 10, 10, 0),
        isRead: false,
        destinationRoute: 'assessor_workspace?tab=appointments&app=APP-2026-SAZRIN-PGR12-1',
        subTab: 'appointments',
        targetEntityId: 'APP-2026-SAZRIN-PGR12-1',
        requiredRole: 'assessor',
      ),
    ];
    _notificationsByPersona[canonicalizePersonaId('assessor_mutalib')] = [
      OrbitNotificationItem(
        id: 'NOTIF-MUTALIB-NOMINATION',
        personaId: 'ACAD-ABDUL-MUTALIB',
        title: 'Assessor Nomination Dossier Assigned',
        message: 'Internal assessor nomination for candidate Sazrin bin Mohd (APP-2026-SAZRIN-PGR12-1) has been confirmed.',
        timestamp: DateTime(2026, 10, 10, 11, 0),
        isRead: false,
        destinationRoute: 'assessor_workspace?tab=appointments&app=APP-2026-SAZRIN-PGR12-1',
        subTab: 'appointments',
        targetEntityId: 'APP-2026-SAZRIN-PGR12-1',
        requiredRole: 'assessor',
      ),
      OrbitNotificationItem(
        id: 'NOTIF-MUTALIB-OFFER',
        personaId: 'ACAD-ABDUL-MUTALIB',
        title: 'Appointment Offer for Proposal Defence Assessment',
        message: 'Official internal assessor appointment offer for candidate Sazrin bin Mohd (APP-2026-SAZRIN-PGR12-1).',
        timestamp: DateTime(2026, 10, 10, 11, 15),
        isRead: false,
        destinationRoute: 'assessor_workspace?tab=appointments&app=APP-2026-SAZRIN-PGR12-1',
        subTab: 'appointments',
        targetEntityId: 'APP-2026-SAZRIN-PGR12-1',
        requiredRole: 'assessor',
      ),
    ];

    _ensureLoaded();
  }

  /// Evaluates whether the given profile is authorized to access the notification destination.
  bool isAuthorizedForProfile(OrbitUserProfile profile, OrbitNotificationItem item) {
    if (item.isStale) return false;
    final itemPersona = canonicalizePersonaId(item.personaId);
    final profilePersona = canonicalizePersonaId(profile.id);
    final academicPersona = profile.academicId != null ? canonicalizePersonaId(profile.academicId!) : '';
    final candidatePersona = profile.candidateId != null ? canonicalizePersonaId(profile.candidateId!) : '';
    if (itemPersona != profilePersona && itemPersona != academicPersona && itemPersona != candidatePersona) return false;

    final role = item.requiredRole;
    if (role == null || role.isEmpty) return true;

    switch (role.toLowerCase()) {
      case 'assessor':
        return profile.isAssessor || profile.isAcademic;
      case 'supervisor':
        return profile.isSupervisor || profile.isCoSupervisor;
      case 'programme_director':
      case 'pd':
        return profile.isProgrammeDirector;
      case 'candidate':
        return profile.isCandidate && profile.candidateId != null;
      case 'academic':
        return profile.isAcademic || profile.isSupervisor || profile.isProgrammeDirector;
      case 'manager':
        return profile.isManager;
      case 'officer':
        return profile.isOfficer;
      default:
        return true;
    }
  }

  /// Get notifications strictly scoped to the provided personaId
  List<OrbitNotificationItem> getNotifications(String personaId) {
    return List.unmodifiable(_notificationsByPersona[canonicalizePersonaId(personaId)] ?? []);
  }

  /// Get unread notification count for personaId
  int getUnreadCount(String personaId) {
    final list = _notificationsByPersona[canonicalizePersonaId(personaId)];
    if (list == null || list.isEmpty) return 0;
    return list.where((n) => !n.isRead).length;
  }

  /// Mark a specific notification as read
  void markAsRead(String personaId, String notificationId) {
    final list = _notificationsByPersona[canonicalizePersonaId(personaId)];
    if (list == null) return;

    final index = list.indexWhere((n) => n.id == notificationId);
    if (index != -1 && !list[index].isRead) {
      list[index] = list[index].copyWith(isRead: true);
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Mark all notifications as read for personaId
  void markAllAsRead(String personaId) {
    final list = _notificationsByPersona[canonicalizePersonaId(personaId)];
    if (list == null) return;

    bool changed = false;
    for (int i = 0; i < list.length; i++) {
      if (!list[i].isRead) {
        list[i] = list[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Add a notification for a persona with deterministic event deduplication
  void addNotification(OrbitNotificationItem item) {
    final targetPersona = canonicalizePersonaId(item.personaId);
    final list = _notificationsByPersona.putIfAbsent(targetPersona, () => []);
    final eventKey = _extractEventKey(item);
    if (list.any((n) => n.id == item.id || _extractEventKey(n) == eventKey)) {
      return;
    }
    list.insert(0, item);
    _saveToStorage();
    notifyListeners();
  }

  /// Remove notifications matching a predicate for a persona, or across all personas.
  void removeNotificationsWhere({
    String? personaId,
    required bool Function(OrbitNotificationItem item) test,
  }) {
    bool changed = false;
    if (personaId != null) {
      final key = canonicalizePersonaId(personaId);
      final list = _notificationsByPersona[key];
      if (list != null) {
        final before = list.length;
        list.removeWhere(test);
        if (list.length != before) changed = true;
      }
    } else {
      for (final list in _notificationsByPersona.values) {
        final before = list.length;
        list.removeWhere(test);
        if (list.length != before) changed = true;
      }
    }
    if (changed) {
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Purges unscheduled hearing notifications for candidate without deleting nomination records.
  void purgeUnscheduledHearingNotificationsForCandidate(String candidateId) {
    removeNotificationsWhere(
      test: (item) {
        final matchesCand = item.targetEntityId == candidateId ||
            item.targetEntityId == 'APP-2026-SAZRIN-PGR12-1' ||
            item.message.toLowerCase().contains('sazrin');
        final isHearing = item.title.toLowerCase().contains('hearing') ||
            item.title.toLowerCase().contains('defence session') ||
            item.message.toLowerCase().contains('hearing') ||
            item.message.toLowerCase().contains('defence scheduled');
        final isNomination = item.title.toLowerCase().contains('nomination') ||
            item.message.toLowerCase().contains('nomination');
        return matchesCand && isHearing && !isNomination;
      },
    );
  }

  /// Reset / clear notifications for testing
  @visibleForTesting
  void resetForTesting() {
    _notificationsByPersona.clear();
    SharedStorageService.remove(_kStorageKey);
    _initDefaults();
    notifyListeners();
  }

  /// Simulates a full browser refresh (Ctrl+R) without clearing browser storage.
  @visibleForTesting
  void simulateBrowserRefresh() {
    _notificationsByPersona.clear();
    _initDefaults();
    notifyListeners();
  }
}
