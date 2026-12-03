// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'package:flutter/foundation.dart';
import 'proposal_payload_repository.dart';

/// Web implementation of durable proposal payload storage using IndexedDB.
/// Provides unbounded storage capacity for large multi-page candidate PDF manuscripts
/// (surviving page reloads, persona switching, and session resets).
class ProposalPayloadStorage {
  static const String _dbName = 'orbit_proposal_storage';
  static const int _dbVersion = 1;
  static const String _storeName = 'proposals';

  static dynamic _db;

  static Future<dynamic> _getDatabase() async {
    if (_db != null) return _db;
    final idbFactory = html.window.indexedDB;
    if (idbFactory == null) return null;

    try {
      _db = await idbFactory.open(
        _dbName,
        version: _dbVersion,
        onUpgradeNeeded: (event) {
          final db = event.target.result;
          if (!db.objectStoreNames.contains(_storeName)) {
            db.createObjectStore(_storeName, keyPath: 'storageKey');
          }
        },
      );
      return _db;
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] IndexedDB open error: $e');
      return null;
    }
  }

  static Future<void> init() async {
    await _getDatabase();
  }

  static Future<bool> savePayload({
    required String storageKey,
    required String applicationId,
    required String candidateId,
    required String documentVersion,
    required String name,
    required int size,
    required String mimeType,
    required String sha256Hash,
    String? candidateUploadSha256,
    required String provenance,
    required DateTime uploadedAt,
    required Uint8List bytes,
  }) async {
    final db = await _getDatabase();
    if (db == null) return false;

    try {
      final tx = db.transaction(_storeName, 'readwrite');
      final store = tx.objectStore(_storeName);

      final record = {
        'storageKey': storageKey,
        'applicationId': applicationId,
        'candidateId': candidateId,
        'documentVersion': documentVersion,
        'name': name,
        'size': size,
        'mimeType': mimeType,
        'sha256Hash': sha256Hash,
        'candidateUploadSha256': candidateUploadSha256,
        'provenance': provenance,
        'uploadedAt': uploadedAt.toIso8601String(),
        'bytes': bytes,
      };

      await store.put(record);
      await tx.completed;
      return true;
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] savePayload error for $storageKey: $e');
      return false;
    }
  }

  static Future<StoredProposalPayload?> getPayload(String storageKey) async {
    final db = await _getDatabase();
    if (db == null) return null;

    try {
      final dynamic tx = db.transaction(_storeName, 'readonly');
      final dynamic store = tx.objectStore(_storeName);
      final dynamic raw = await store.getObject(storageKey);
      await tx.completed;

      if (raw is Map) {
        return _parsePayloadFromMap(raw);
      }
      return null;
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] getPayload error for $storageKey: $e');
      return null;
    }
  }

  static Future<List<StoredProposalPayload>> getAllPayloads() async {
    final db = await _getDatabase();
    if (db == null) return const [];

    final list = <StoredProposalPayload>[];
    try {
      final tx = db.transaction(_storeName, 'readonly');
      final store = tx.objectStore(_storeName);
      final stream = store.openCursor(autoAdvance: true);

      await for (final cursor in stream) {
        final val = cursor.value;
        if (val is Map) {
          final payload = _parsePayloadFromMap(val);
          if (payload != null) {
            list.add(payload);
          }
        }
      }
      await tx.completed;
      return list;
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] getAllPayloads error: $e');
      return const [];
    }
  }

  static Future<void> deletePayload(String storageKey) async {
    final db = await _getDatabase();
    if (db == null) return;

    try {
      final tx = db.transaction(_storeName, 'readwrite');
      final store = tx.objectStore(_storeName);
      await store.delete(storageKey);
      await tx.completed;
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] deletePayload error for $storageKey: $e');
    }
  }

  static StoredProposalPayload? _parsePayloadFromMap(Map raw) {
    try {
      final rawBytes = raw['bytes'];
      Uint8List bytes;
      if (rawBytes is Uint8List) {
        bytes = rawBytes;
      } else if (rawBytes is List<int>) {
        bytes = Uint8List.fromList(rawBytes);
      } else if (rawBytes is List) {
        bytes = Uint8List.fromList(List<int>.from(rawBytes));
      } else {
        return null;
      }

      if (bytes.isEmpty) return null;

      final dtStr = raw['uploadedAt'] as String?;
      final dt = dtStr != null ? (DateTime.tryParse(dtStr) ?? DateTime.now()) : DateTime.now();

      return StoredProposalPayload(
        applicationId: raw['applicationId'] as String? ?? '',
        candidateId: raw['candidateId'] as String? ?? '',
        documentVersion: raw['documentVersion'] as String? ?? 'v1.0',
        name: raw['name'] as String? ?? '',
        size: raw['size'] as int? ?? bytes.length,
        mimeType: raw['mimeType'] as String? ?? ProposalPayloadRepository.pdfMimeType,
        sha256Hash: raw['sha256Hash'] as String? ?? '',
        candidateUploadSha256: raw['candidateUploadSha256'] as String?,
        provenance: raw['provenance'] as String? ?? 'candidate_upload',
        uploadedAt: dt,
        bytes: bytes,
      );
    } catch (e) {
      debugPrint('[ProposalPayloadStorage] Error parsing payload from map: $e');
      return null;
    }
  }
}
