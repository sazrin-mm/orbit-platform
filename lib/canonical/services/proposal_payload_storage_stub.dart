import 'dart:typed_data';
import 'proposal_payload_repository.dart';

/// VM / Unit test fallback implementation for durable proposal storage.
class ProposalPayloadStorage {
  static final Map<String, StoredProposalPayload> _inMemoryStore = {};

  static Future<void> init() async {}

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
    final payload = StoredProposalPayload(
      applicationId: applicationId,
      candidateId: candidateId,
      documentVersion: documentVersion,
      name: name,
      size: size,
      mimeType: mimeType,
      sha256Hash: sha256Hash,
      candidateUploadSha256: candidateUploadSha256,
      provenance: provenance,
      uploadedAt: uploadedAt,
      bytes: bytes,
    );
    _inMemoryStore[storageKey] = payload;
    return true;
  }

  static Future<StoredProposalPayload?> getPayload(String storageKey) async {
    return _inMemoryStore[storageKey];
  }

  static Future<List<StoredProposalPayload>> getAllPayloads() async {
    return _inMemoryStore.values.toList();
  }

  static Future<void> deletePayload(String storageKey) async {
    _inMemoryStore.remove(storageKey);
  }
}
