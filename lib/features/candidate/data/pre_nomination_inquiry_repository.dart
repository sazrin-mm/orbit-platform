import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/services/shared_storage/shared_storage.dart';

/// Pre-nomination inquiry message record exchanged between candidate and prospective academic.
class PreNominationMessage {
  const PreNominationMessage({
    required this.id,
    required this.threadKey,
    required this.senderId,
    required this.senderName,
    required this.senderRole, // e.g., 'Candidate', 'Prospective Supervisor', 'Admin / Secretariat'
    required this.receiverId,
    required this.receiverName,
    required this.text,
    required this.timestamp,
    this.attachment,
    this.isPrototypeInMemory = true,
    this.isRead = false,
  });

  final String id;
  final String threadKey;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String receiverId;
  final String receiverName;
  final String text;
  final DateTime timestamp;
  final OrbitPlatformFile? attachment;
  final bool isPrototypeInMemory;
  final bool isRead;

  bool get hasAttachment => attachment != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'threadKey': threadKey,
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'isPrototypeInMemory': isPrototypeInMemory,
        'isRead': isRead,
        if (attachment != null)
          'attachment': {
            'name': attachment!.name,
            'size': attachment!.size,
            'bytes': attachment!.bytes != null ? base64Encode(attachment!.bytes!) : null,
            'dataUrl': attachment!.dataUrl,
            'extension': attachment!.extension,
            'mimeType': attachment!.mimeType,
          },
      };

  factory PreNominationMessage.fromJson(Map<String, dynamic> json) => PreNominationMessage(
        id: json['id'] as String,
        threadKey: json['threadKey'] as String,
        senderId: json['senderId'] as String,
        senderName: json['senderName'] as String,
        senderRole: json['senderRole'] as String,
        receiverId: json['receiverId'] as String,
        receiverName: json['receiverName'] as String,
        text: json['text'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        isPrototypeInMemory: json['isPrototypeInMemory'] as bool? ?? true,
        isRead: json['isRead'] as bool? ?? false,
        attachment: json['attachment'] != null
            ? OrbitPlatformFile(
                name: json['attachment']['name'] as String,
                size: json['attachment']['size'] as int,
                bytes: json['attachment']['bytes'] != null
                    ? base64Decode(json['attachment']['bytes'] as String)
                    : null,
                dataUrl: json['attachment']['dataUrl'] as String?,
                extension: json['attachment']['extension'] as String?,
                mimeType: json['attachment']['mimeType'] as String?,
              )
            : null,
      );

  PreNominationMessage copyWith({
    String? id,
    String? threadKey,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? receiverId,
    String? receiverName,
    String? text,
    DateTime? timestamp,
    OrbitPlatformFile? attachment,
    bool? isPrototypeInMemory,
    bool? isRead,
  }) {
    return PreNominationMessage(
      id: id ?? this.id,
      threadKey: threadKey ?? this.threadKey,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      receiverId: receiverId ?? this.receiverId,
      receiverName: receiverName ?? this.receiverName,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      attachment: attachment ?? this.attachment,
      isPrototypeInMemory: isPrototypeInMemory ?? this.isPrototypeInMemory,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Represents an inquiry thread summary for prospective supervisor workspace views.
class PreNominationThreadSummary {
  const PreNominationThreadSummary({
    required this.threadKey,
    required this.candidateId,
    required this.candidateName,
    required this.recipientAcademicId,
    required this.recipientAcademicName,
    required this.messages,
    required this.unreadCount,
    required this.lastUpdated,
  });

  final String threadKey;
  final String candidateId;
  final String candidateName;
  final String recipientAcademicId;
  final String recipientAcademicName;
  final List<PreNominationMessage> messages;
  final int unreadCount;
  final DateTime lastUpdated;

  PreNominationMessage get latestMessage => messages.last;
  bool get hasUnread => unreadCount > 0;
  bool get hasAttachment => messages.any((m) => m.hasAttachment);
}

/// In-memory repository managing pre-nomination inquiry threads and research synopsis attachments.
/// Access is strictly constrained to the authorized candidate, prospective supervisor, and OUMGC staff.
class PreNominationInquiryRepository {
  PreNominationInquiryRepository._();

  static const String _kStorageKey = 'orbit_pre_nomination_threads_v1';
  static final Map<String, List<PreNominationMessage>> _threads = {};

  static void _ensureLoaded() {
    if (_threads.isNotEmpty) return;
    final storedJson = SharedStorageService.getString(_kStorageKey);
    if (storedJson == null || storedJson.isEmpty) return;
    try {
      final decoded = jsonDecode(storedJson) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final list = (entry.value as List)
            .map((item) => PreNominationMessage.fromJson(item as Map<String, dynamic>))
            .toList();
        _threads[entry.key] = list;
      }
    } catch (e) {
      debugPrint('Failed to load stored pre-nomination threads: $e');
    }
  }

  static void _saveToStorage() {
    try {
      final map = <String, dynamic>{};
      for (final entry in _threads.entries) {
        map[entry.key] = entry.value.map((m) => m.toJson()).toList();
      }
      SharedStorageService.setString(_kStorageKey, jsonEncode(map));
    } catch (e) {
      debugPrint('Failed to save pre-nomination threads to storage: $e');
    }
  }

  static const String canonicalHamzahId = 'ACAD-HAMZAH-IBRAHIM';
  static const String canonicalNorainiId = 'ACAD-NORAINI-AHMAD';
  static const String canonicalDavidWongId = 'ACAD-DAVID-WONG';
  static const String canonicalFaridahHassanId = 'ACAD-FARIDAH-HASSAN';
  static const String canonicalNorAziahId = 'ACAD-NOR-AZIAH';
  static const String canonicalHarvinderKaurId = 'ACAD-HARVINDER-KAUR';

  /// Canonicalizes candidate identifiers to eliminate casing, persona prefix, and alias divergences.
  static String canonicalizeCandidateId(String id) {
    final clean = id.trim().toLowerCase();
    if (clean == 'candidate_ahmad' || clean.contains('razak')) {
      return 'CGS-2023-8819';
    }
    if (clean == 'candidate_aisyah' || clean.contains('aisyah')) {
      return 'CGS-2024-9102';
    }
    if (clean == 'candidate_siti_hajar' || clean.contains('siti hajar') || clean.contains('siti_hajar')) {
      return 'CGS-2022-7712';
    }
    return id.trim().toUpperCase();
  }

  /// Canonicalizes candidate persona identifiers to the established persona IDs (e.g. candidate_ahmad, candidate_aisyah).
  static String canonicalizeCandidatePersonaId(String id) {
    final clean = id.trim().toLowerCase();
    if (clean == 'cgs-2023-8819' || clean == 'candidate_ahmad' || clean.contains('ahmad') || clean.contains('razak')) {
      return 'candidate_ahmad';
    }
    if (clean == 'cgs-2024-9102' || clean == 'candidate_aisyah' || clean.contains('aisyah')) {
      return 'candidate_aisyah';
    }
    if (clean == 'cgs-2022-7712' || clean == 'candidate_siti_hajar' || clean.contains('siti hajar') || clean.contains('siti_hajar')) {
      return 'candidate_siti_hajar';
    }
    return id.trim();
  }

  /// Canonicalizes academic identifiers to eliminate casing, title, and alias divergences.
  /// All boundary inputs are normalized to the canonical institutional identity.
  static String canonicalizeAcademicId(String id) {
    final clean = id.trim().toLowerCase();
    if (clean == 'acad-hamzah-ibrahim' ||
        clean == 'supervisor_hamzah' ||
        clean == 'assessor_examiner_hamzah' ||
        clean == 'acad-01' ||
        clean.contains('hamzah')) {
      return canonicalHamzahId;
    }
    if (clean == 'co_supervisor_noraini' ||
        clean == 'acad-noraini-ahmad' ||
        clean == 'acad-02' ||
        clean.contains('noraini')) {
      return canonicalNorainiId;
    }
    if (clean == 'pd_david_wong' ||
        clean == 'acad-david-wong' ||
        clean == 'acad-07' ||
        clean.contains('david wong') ||
        clean.contains('david_wong')) {
      return canonicalDavidWongId;
    }
    if (clean == 'pd_faridah' ||
        clean == 'acad-faridah-hassan' ||
        clean.contains('pd_faridah') ||
        (clean.contains('faridah') && clean.contains('hassan'))) {
      return canonicalFaridahHassanId;
    }
    if (clean == 'pd_nor_aziah' || clean == 'acad-nor-aziah' || clean.contains('nor_aziah') || clean.contains('nor aziah')) {
      return canonicalNorAziahId;
    }
    if (clean == 'pd_harvinder' ||
        clean == 'acad-harvinder-kaur' ||
        clean == 'harvinder kaur' ||
        (clean.contains('harvinder') && clean.contains('kaur'))) {
      return canonicalHarvinderKaurId;
    }
    if (clean == 'acad-harvinder-singh' || clean.contains('harvinder singh')) {
      return 'ACAD-HARVINDER-SINGH'; // Explicit rejection: must never resolve to Harvinder Kaur
    }
    return id.trim().toUpperCase();
  }

  static String getThreadKey(String candidateId, String academicId) {
    final c = canonicalizeCandidateId(candidateId);
    final a = canonicalizeAcademicId(academicId);
    return '${c}_$a';
  }

  /// Retrieves inquiry messages for a candidate-academic thread.
  /// Enforces access restriction: only the authorized candidate, prospective supervisor,
  /// or authorized OUMGC staff/admin may view the thread.
  static List<PreNominationMessage> getMessages({
    required String candidateId,
    required String academicId,
    required String viewerId,
    bool isStaffOrAdmin = false,
  }) {
    final canonicalC = canonicalizeCandidateId(candidateId);
    final canonicalA = canonicalizeAcademicId(academicId);
    final canonicalV = canonicalizeCandidateId(viewerId);
    final canonicalAcademicViewer = canonicalizeAcademicId(viewerId);

    final isAuthorized = isStaffOrAdmin ||
        canonicalV == canonicalC ||
        canonicalAcademicViewer == canonicalA ||
        viewerId.trim().toUpperCase() == canonicalC;

    if (!isAuthorized) {
      return const [];
    }

    _ensureLoaded();

    final key = getThreadKey(candidateId, academicId);
    final list = _threads[key];
    if (list != null) {
      return List.unmodifiable(list);
    }

    // Fallback scan for threads matching candidate and academic canonically
    for (final entry in _threads.entries) {
      if (entry.key.startsWith('${canonicalC}_') &&
          (entry.key.endsWith('_$canonicalA') ||
           (canonicalA == canonicalHamzahId && entry.key.endsWith('_supervisor_hamzah')))) {
        return List.unmodifiable(entry.value);
      }
    }
    return const [];
  }

  /// Dispatches a pre-nomination message and preserves attached research document.
  static void sendMessage(PreNominationMessage message) {
    _ensureLoaded();
    final list = _threads.putIfAbsent(message.threadKey, () => <PreNominationMessage>[]);
    list.add(message);
    _saveToStorage();

    // Notify recipient supervisor if sender is candidate
    if (message.senderRole.toLowerCase().contains('candidate')) {
      final canonicalRecipient = canonicalizeAcademicId(message.receiverId);
      final candidateId = canonicalizeCandidateId(message.senderId);
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-PNM-${message.id}',
          personaId: canonicalRecipient,
          title: 'New Pre-Nomination Inquiry',
          message: '${message.senderName} ($candidateId) sent a prospective supervision inquiry${message.hasAttachment ? " with attachment ${message.attachment!.name}" : ""}.',
          timestamp: message.timestamp,
          isRead: false,
          destinationRoute: 'supervisor_workspace?tab=pre_nomination_inquiries',
          subTab: 'pre_nomination_inquiries',
          targetEntityId: null,
          requiredRole: 'supervisor',
        ),
      );
    } else {
      // Outbound candidate notification on supervisor reply
      final candidatePersona = canonicalizeCandidatePersonaId(message.receiverId);
      final candidateId = canonicalizeCandidateId(message.receiverId);
      final attachNote = message.hasAttachment
          ? ' with attachment ${message.attachment!.name}'
          : '';
      final snippet = message.text.length > 100
          ? '${message.text.substring(0, 97)}...'
          : message.text;
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-PNM-REPLY-${message.id}',
          personaId: candidatePersona,
          title: 'Reply from ${message.senderName}',
          message: '${message.senderName} replied to your prospective supervision inquiry$attachNote: "$snippet"',
          timestamp: message.timestamp,
          isRead: false,
          destinationRoute: 'candidate_supervision',
          subTab: 'pre_nomination_contact',
          targetEntityId: candidateId,
          requiredRole: 'candidate',
        ),
      );
    }
  }

  /// Retrieves all pre-nomination threads for a prospective academic supervisor.
  /// Strictly constrained: viewerId MUST match canonical academicId, or viewer must be staff/admin.
  static List<PreNominationThreadSummary> getThreadsForAcademic({
    required String academicId,
    required String viewerId,
    bool isStaffOrAdmin = false,
  }) {
    final canonicalTarget = canonicalizeAcademicId(academicId);
    final canonicalViewer = canonicalizeAcademicId(viewerId);

    if (!isStaffOrAdmin && (canonicalViewer != canonicalTarget || canonicalTarget.isEmpty)) {
      return const [];
    }

    _ensureLoaded();
    final results = <PreNominationThreadSummary>[];

    for (final entry in _threads.entries) {
      final msgs = entry.value;
      if (msgs.isEmpty) continue;

      final firstMsg = msgs.first;
      final msgAcademicCanonical = canonicalizeAcademicId(
        firstMsg.senderRole.toLowerCase().contains('candidate') ? firstMsg.receiverId : firstMsg.senderId,
      );

      final keyMatches = entry.key.endsWith('_$canonicalTarget') ||
          (canonicalTarget == canonicalHamzahId && entry.key.endsWith('_supervisor_hamzah'));
      if (msgAcademicCanonical == canonicalTarget || keyMatches) {
        final unreadCount = msgs.where((m) =>
          canonicalizeAcademicId(m.receiverId) == canonicalTarget && !m.isRead
        ).length;

        final candidateId = firstMsg.senderRole.toLowerCase().contains('candidate')
            ? canonicalizeCandidateId(firstMsg.senderId)
            : canonicalizeCandidateId(firstMsg.receiverId);
        final candidateName = firstMsg.senderRole.toLowerCase().contains('candidate')
            ? firstMsg.senderName
            : firstMsg.receiverName;
        final academicName = firstMsg.senderRole.toLowerCase().contains('candidate')
            ? firstMsg.receiverName
            : firstMsg.senderName;

        results.add(
          PreNominationThreadSummary(
            threadKey: entry.key,
            candidateId: candidateId,
            candidateName: candidateName,
            recipientAcademicId: canonicalTarget,
            recipientAcademicName: academicName,
            messages: List.unmodifiable(msgs),
            unreadCount: unreadCount,
            lastUpdated: msgs.last.timestamp,
          ),
        );
      }
    }

    results.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    return results;
  }

  /// Marks messages in thread addressed to readerId as read.
  static void markThreadAsRead({
    required String threadKey,
    required String readerId,
  }) {
    _ensureLoaded();
    final list = _threads[threadKey];
    if (list == null) return;
    final canonicalAcademic = canonicalizeAcademicId(readerId);
    final canonicalCandidate = canonicalizeCandidateId(readerId);
    bool changed = false;
    for (int i = 0; i < list.length; i++) {
      final msg = list[i];
      final recAcademic = canonicalizeAcademicId(msg.receiverId);
      final recCandidate = canonicalizeCandidateId(msg.receiverId);
      if ((recAcademic == canonicalAcademic || recCandidate == canonicalCandidate) && !msg.isRead) {
        list[i] = msg.copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      _saveToStorage();
    }
  }

  /// Gets unread count for an academic.
  static int getUnreadCountForAcademic({
    required String academicId,
    required String viewerId,
    bool isStaffOrAdmin = false,
  }) {
    final threads = getThreadsForAcademic(
      academicId: academicId,
      viewerId: viewerId,
      isStaffOrAdmin: isStaffOrAdmin,
    );
    int sum = 0;
    for (final t in threads) {
      sum += t.unreadCount;
    }
    return sum;
  }

  /// Dispatches supervisor reply into the existing pre-nomination thread.
  static PreNominationMessage replyToThread({
    required String threadKey,
    required String senderAcademicId,
    required String senderAcademicName,
    required String candidateId,
    required String candidateName,
    required String text,
    OrbitPlatformFile? attachment,
  }) {
    final now = DateTime.now();
    final reply = PreNominationMessage(
      id: 'pnm-${now.millisecondsSinceEpoch}',
      threadKey: threadKey,
      senderId: canonicalizeAcademicId(senderAcademicId),
      senderName: senderAcademicName,
      senderRole: 'Prospective Supervisor',
      receiverId: canonicalizeCandidateId(candidateId),
      receiverName: candidateName,
      text: text,
      timestamp: now,
      attachment: attachment,
      isPrototypeInMemory: true,
      isRead: false,
    );
    sendMessage(reply);
    return reply;
  }

  /// Clears in-memory threads (used in test teardown).
  static void clear() {
    _threads.clear();
    SharedStorageService.remove(_kStorageKey);
  }

  /// Clears only the in-memory cache to simulate a full browser refresh without clearing storage.
  @visibleForTesting
  static void clearMemoryCacheOnly() {
    _threads.clear();
  }
}
