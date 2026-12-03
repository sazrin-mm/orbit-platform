import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../shared/services/shared_storage/shared_storage.dart';
import '../models/governance_models.dart';

/// Represents a locked, concluded, or uploaded historic PGC / MJPAU committee paper & minutes PDF
/// stored in the Past Committee Papers & Historical Minutes Archive workspace.
class ArchivedCommitteePaperEntry {
  const ArchivedCommitteePaperEntry({
    required this.id,
    required this.committee,
    required this.year,
    required this.facultyCode,
    required this.facultyName,
    required this.cycleCode,
    required this.meetingRef,
    required this.paperTitle,
    required this.minutesReference,
    required this.meetingDate,
    required this.statusLabel,
    required this.fileName,
    required this.fileSizeFormatted,
    required this.totalCases,
    required this.archivedBy,
    required this.archivedAt,
    this.isUploadedHistoric = false,
    this.summaryExcerpt = '',
    this.pdfBytes,
  });

  final String id;
  final CommitteeType committee;
  final String year;
  final String facultyCode; // 'FBM', 'FoE', 'FTAS', 'FCA', 'FSSH', 'University-Wide'
  final String facultyName;
  final String cycleCode;
  final String meetingRef;
  final String paperTitle;
  final String minutesReference;
  final String meetingDate;
  final String statusLabel;
  final String fileName;
  final String fileSizeFormatted;
  final int totalCases;
  final String archivedBy;
  final String archivedAt;
  final bool isUploadedHistoric;
  final String summaryExcerpt;
  final Uint8List? pdfBytes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'committee': committee == CommitteeType.pgc ? 'pgc' : 'mjpau',
        'year': year,
        'facultyCode': facultyCode,
        'facultyName': facultyName,
        'cycleCode': cycleCode,
        'meetingRef': meetingRef,
        'paperTitle': paperTitle,
        'minutesReference': minutesReference,
        'meetingDate': meetingDate,
        'statusLabel': statusLabel,
        'fileName': fileName,
        'fileSizeFormatted': fileSizeFormatted,
        'totalCases': totalCases,
        'archivedBy': archivedBy,
        'archivedAt': archivedAt,
        'isUploadedHistoric': isUploadedHistoric,
        'summaryExcerpt': summaryExcerpt,
      };

  factory ArchivedCommitteePaperEntry.fromJson(Map<String, dynamic> json) {
    return ArchivedCommitteePaperEntry(
      id: json['id']?.toString() ?? '',
      committee: json['committee'] == 'pgc' ? CommitteeType.pgc : CommitteeType.mjpau,
      year: json['year']?.toString() ?? '2026',
      facultyCode: json['facultyCode']?.toString() ?? 'University-Wide',
      facultyName: json['facultyName']?.toString() ?? 'University-Wide (Institutional)',
      cycleCode: json['cycleCode']?.toString() ?? '',
      meetingRef: json['meetingRef']?.toString() ?? '',
      paperTitle: json['paperTitle']?.toString() ?? '',
      minutesReference: json['minutesReference']?.toString() ?? '',
      meetingDate: json['meetingDate']?.toString() ?? '',
      statusLabel: json['statusLabel']?.toString() ?? 'Archived & Locked (PDF)',
      fileName: json['fileName']?.toString() ?? 'Committee_Paper.pdf',
      fileSizeFormatted: json['fileSizeFormatted']?.toString() ?? '1.2 MB',
      totalCases: (json['totalCases'] as num?)?.toInt() ?? 0,
      archivedBy: json['archivedBy']?.toString() ?? 'OUMGC Secretariat',
      archivedAt: json['archivedAt']?.toString() ?? '',
      isUploadedHistoric: json['isUploadedHistoric'] == true,
      summaryExcerpt: json['summaryExcerpt']?.toString() ?? '',
    );
  }
}

/// Central repository & notifier for concluded and historic PGC & MJPAU papers (PDF).
class ArchivedCommitteePaperService extends ChangeNotifier {
  ArchivedCommitteePaperService._() {
    _load();
  }

  static final ArchivedCommitteePaperService instance = ArchivedCommitteePaperService._();
  static const String _storageKey = 'orbit_archived_committee_papers_v1';

  final Map<String, Uint8List> _inMemoryPdfBytes = {};
  List<ArchivedCommitteePaperEntry> _entries = [];

  List<ArchivedCommitteePaperEntry> get entries => List.unmodifiable(_entries);

  void resetForTesting() {
    _inMemoryPdfBytes.clear();
    SharedStorageService.remove(_storageKey);
    _entries = List.of(_seedEntries);
    notifyListeners();
  }

  void _load() {
    final raw = SharedStorageService.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _entries = decoded
            .map((e) => ArchivedCommitteePaperEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        return;
      } catch (_) {}
    }
    _entries = List.of(_seedEntries);
  }

  void _persist() {
    try {
      SharedStorageService.setString(
        _storageKey,
        jsonEncode(_entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Automatically transfers & locks both the PGC Paper and MJPAU Paper into the archive
  /// as soon as the MJPAU meeting decision is concluded for a cycle/faculty.
  void archiveConcludedCyclePapers({
    required String mjpauCycleCode,
    required String pgcCycleCode,
    required String facultyCode,
    required String facultyName,
    required String minutesReference,
    required String meetingDate,
    required int totalCases,
    required String recordedBy,
  }) {
    final mjpauMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(mjpauCycleCode);
    final pgcMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(pgcCycleCode);
    final yearMatch = RegExp(r'20\d{2}').firstMatch(mjpauCycleCode);
    final year = yearMatch?.group(0) ?? '2026';
    final cleanFac = facultyCode.trim().isEmpty ? 'University-Wide' : facultyCode.trim();
    final safeRef = mjpauMeetingRef.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    final safePgcRef = pgcMeetingRef.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    final nowStr = 'Transferred on $meetingDate';

    final mjpauEntry = ArchivedCommitteePaperEntry(
      id: 'ARCH-MJPAU-$cleanFac-$safeRef',
      committee: CommitteeType.mjpau,
      year: year,
      facultyCode: cleanFac,
      facultyName: facultyName,
      cycleCode: mjpauCycleCode,
      meetingRef: mjpauMeetingRef,
      paperTitle: 'Kertas MJPAU $cleanFac ($mjpauMeetingRef) — Official Concluded Bundle & Minutes',
      minutesReference: minutesReference,
      meetingDate: meetingDate,
      statusLabel: 'Approved by MJPAU ($mjpauMeetingRef) · Locked',
      fileName: 'KERTAS_MJPAU_${cleanFac}_$safeRef.pdf',
      fileSizeFormatted: '1.8 MB',
      totalCases: totalCases,
      archivedBy: recordedBy,
      archivedAt: nowStr,
      summaryExcerpt:
          'Official locked MJPAU Paper & Confirmed Minutes ($minutesReference) for $facultyName ($totalCases candidate cases). Automatically transferred upon MJPAU conclusion.',
    );

    final pgcEntry = ArchivedCommitteePaperEntry(
      id: 'ARCH-PGC-$cleanFac-$safePgcRef-$safeRef',
      committee: CommitteeType.pgc,
      year: year,
      facultyCode: cleanFac,
      facultyName: facultyName,
      cycleCode: pgcCycleCode,
      meetingRef: pgcMeetingRef,
      paperTitle: 'Kertas PGC $cleanFac ($pgcMeetingRef) — Upstream Endorsed Snapshot',
      minutesReference: 'Linked to $minutesReference',
      meetingDate: meetingDate,
      statusLabel: 'Concluded & Locked (MJPAU $mjpauMeetingRef)',
      fileName: 'KERTAS_PGC_${cleanFac}_$safePgcRef.pdf',
      fileSizeFormatted: '1.5 MB',
      totalCases: totalCases,
      archivedBy: recordedBy,
      archivedAt: nowStr,
      summaryExcerpt:
          'Locked Postgraduate Committee (PGC) deliberation paper for $facultyName ($pgcMeetingRef), permanently sealed following MJPAU $mjpauMeetingRef ratification.',
    );

    _entries.removeWhere((e) => e.id == mjpauEntry.id || e.id == pgcEntry.id);
    _entries.insert(0, pgcEntry);
    _entries.insert(0, mjpauEntry);
    _persist();
    notifyListeners();
  }

  /// Adds an admin-uploaded historic PGC or MJPAU paper / minutes PDF classified by year & faculty.
  ArchivedCommitteePaperEntry uploadHistoricPaper({
    required CommitteeType committee,
    required String year,
    required String facultyCode,
    required String facultyName,
    required String meetingRef,
    required String paperTitle,
    required String minutesReference,
    required String meetingDate,
    required String uploadedBy,
    int totalCases = 0,
    OrbitPlatformFile? pdfFile,
    String notes = '',
  }) {
    final id = 'HIST-${committee == CommitteeType.pgc ? "PGC" : "MJPAU"}-${DateTime.now().millisecondsSinceEpoch}';
    final safeRef = meetingRef.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_');
    final fileName = (pdfFile != null && pdfFile.name.trim().isNotEmpty)
        ? (pdfFile.name.toLowerCase().endsWith('.pdf') ? pdfFile.name : '${pdfFile.name}.pdf')
        : 'HISTORIC_${committee == CommitteeType.pgc ? "PGC" : "MJPAU"}_${facultyCode}_${safeRef}_$year.pdf';
    final sizeFormatted = pdfFile != null && pdfFile.size > 0
        ? '${(pdfFile.size / 1024).toStringAsFixed(1)} KB'
        : '1.4 MB';

    if (pdfFile?.bytes != null) {
      _inMemoryPdfBytes[id] = pdfFile!.bytes!;
    }

    final entry = ArchivedCommitteePaperEntry(
      id: id,
      committee: committee,
      year: year,
      facultyCode: facultyCode,
      facultyName: facultyName,
      cycleCode: '${committee == CommitteeType.pgc ? "PGC" : "MJPAU"} $meetingRef',
      meetingRef: meetingRef,
      paperTitle: paperTitle,
      minutesReference: minutesReference,
      meetingDate: meetingDate,
      statusLabel: 'Historic Archive · Locked (PDF)',
      fileName: fileName,
      fileSizeFormatted: sizeFormatted,
      totalCases: totalCases,
      archivedBy: uploadedBy,
      archivedAt: 'Uploaded Historic Record',
      isUploadedHistoric: true,
      summaryExcerpt: notes.isNotEmpty
          ? notes
          : 'Uploaded historic ${committee.shortLabel} committee paper and confirmed minutes ($year · $facultyName).',
      pdfBytes: pdfFile?.bytes,
    );

    _entries.insert(0, entry);
    _persist();
    notifyListeners();
    return entry;
  }

  OrbitPlatformFile buildPreviewPdfFile(ArchivedCommitteePaperEntry entry) {
    final cachedBytes = _inMemoryPdfBytes[entry.id] ?? entry.pdfBytes;
    final bytes = cachedBytes ?? _generateMinimalValidPdfBytes(entry);
    return OrbitPlatformFile(
      name: entry.fileName,
      size: bytes.length,
      bytes: bytes,
      extension: 'pdf',
      mimeType: 'application/pdf',
    );
  }

  Uint8List _generateMinimalValidPdfBytes(ArchivedCommitteePaperEntry entry) {
    String esc(String s) => s
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');

    final lines = <String>[
      'OPEN UNIVERSITY MALAYSIA (OUM) - GRADUATE CENTRE (OUMGC)',
      'OFFICIAL ARCHIVED COMMITTEE PAPER & MINUTES RECORD (LOCKED PDF)',
      '------------------------------------------------------------------------',
      'Committee      : ${entry.committee == CommitteeType.pgc ? "Postgraduate Committee (PGC)" : "University Academic Management Committee (MJPAU)"}',
      'Classification : Year ${entry.year} | Faculty: ${entry.facultyName} (${entry.facultyCode})',
      'Meeting Ref    : ${entry.meetingRef} (${entry.cycleCode})',
      'Meeting Date   : ${entry.meetingDate}',
      'Minutes Ref    : ${entry.minutesReference}',
      'Status         : ${entry.statusLabel}',
      'Total Cases    : ${entry.totalCases}',
      'Archived By    : ${entry.archivedBy}',
      '------------------------------------------------------------------------',
      'Paper Title: ${entry.paperTitle}',
      '',
      entry.summaryExcerpt,
      '',
      'IMMUTABILITY NOTICE: This committee paper and minutes record has been',
      'permanently locked following official MJPAU ratification and cannot be edited.',
    ];

    final contentBuf = StringBuffer('BT\n/F1 11 Tf\n50 760 Td\n16 TL\n');
    for (final line in lines) {
      contentBuf.writeln('(${esc(line)}) Tj T*');
    }
    contentBuf.write('ET');
    final stream = contentBuf.toString();

    final obj1 = '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n';
    final obj2 = '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n';
    final obj3 =
        '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >> endobj\n';
    final obj4 = '4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n';
    final obj5 = '5 0 obj << /Length ${stream.length} >>\nstream\n$stream\nendstream\nendobj\n';

    final header = '%PDF-1.4\n';
    final o1 = header.length;
    final o2 = o1 + obj1.length;
    final o3 = o2 + obj2.length;
    final o4 = o3 + obj3.length;
    final o5 = o4 + obj4.length;
    final xrefPos = o5 + obj5.length;

    String pad10(int v) => v.toString().padLeft(10, '0');
    final pdf = '$header$obj1$obj2$obj3$obj4$obj5'
        'xref\n0 6\n'
        '0000000000 65535 f \n'
        '${pad10(o1)} 00000 n \n'
        '${pad10(o2)} 00000 n \n'
        '${pad10(o3)} 00000 n \n'
        '${pad10(o4)} 00000 n \n'
        '${pad10(o5)} 00000 n \n'
        'trailer << /Size 6 /Root 1 0 R >>\n'
        'startxref\n$xrefPos\n%%EOF';
    return Uint8List.fromList(utf8.encode(pdf));
  }

  static const List<ArchivedCommitteePaperEntry> _seedEntries = [
    ArchivedCommitteePaperEntry(
      id: 'SEED-MJPAU-FBM-08-2026',
      committee: CommitteeType.mjpau,
      year: '2026',
      facultyCode: 'FBM',
      facultyName: 'Faculty of Business and Management (FBM)',
      cycleCode: 'MJPAU Cycle 08/2026',
      meetingRef: 'Bil. 08/2026',
      paperTitle: 'Kertas MJPAU FBM (Bil. 08/2026) — Pelantikan Penyelia & Penilai',
      minutesReference: 'MIN-MJPAU-2026/08-ITEM-4.1',
      meetingDate: '12 Sep 2026',
      statusLabel: 'Approved by MJPAU (Bil. 08/2026) · Locked',
      fileName: 'KERTAS_MJPAU_FBM_BIL_08_2026.pdf',
      fileSizeFormatted: '2.1 MB',
      totalCases: 6,
      archivedBy: 'Nor Munira Binti Mahmood',
      archivedAt: 'Transferred on 12 Sep 2026',
      summaryExcerpt:
          'Concluded MJPAU Bil. 08/2026 paper and confirmed minutes for FBM covering Nurul Aini binti Kassim (PGR12-1) and 5 doctoral candidature cases.',
    ),
    ArchivedCommitteePaperEntry(
      id: 'SEED-PGC-FBM-08-2026',
      committee: CommitteeType.pgc,
      year: '2026',
      facultyCode: 'FBM',
      facultyName: 'Faculty of Business and Management (FBM)',
      cycleCode: 'PGC Cycle 08/2026',
      meetingRef: 'Bil. 08/2026',
      paperTitle: 'Kertas PGC FBM (Bil. 08/2026) — Upstream Endorsed Snapshot',
      minutesReference: 'MIN-PGC-FBM-2026/08',
      meetingDate: '28 Aug 2026',
      statusLabel: 'Concluded & Locked (MJPAU Bil. 08/2026)',
      fileName: 'KERTAS_PGC_FBM_BIL_08_2026.pdf',
      fileSizeFormatted: '1.7 MB',
      totalCases: 6,
      archivedBy: 'Nor Munira Binti Mahmood',
      archivedAt: 'Transferred on 12 Sep 2026',
      summaryExcerpt:
          'Locked FBM PGC Bil. 08/2026 deliberation snapshot sealed after MJPAU Bil. 08/2026 ratification.',
    ),
    ArchivedCommitteePaperEntry(
      id: 'SEED-MJPAU-FOE-11-2025',
      committee: CommitteeType.mjpau,
      year: '2025',
      facultyCode: 'FoE',
      facultyName: 'Faculty of Education (FoE)',
      cycleCode: 'MJPAU Cycle 11/2025',
      meetingRef: 'Bil. 11/2025',
      paperTitle: 'Kertas MJPAU FoE (Bil. 11/2025) — Doctoral Viva & Supervision Panel',
      minutesReference: 'MIN-MJPAU-2025/11-ITEM-5.3',
      meetingDate: '19 Nov 2025',
      statusLabel: 'Approved by MJPAU (Bil. 11/2025) · Locked',
      fileName: 'KERTAS_MJPAU_FOE_BIL_11_2025.pdf',
      fileSizeFormatted: '2.4 MB',
      totalCases: 9,
      archivedBy: 'Muhammad Azrul Bin Mosri',
      archivedAt: 'Historic Archive (2025)',
      isUploadedHistoric: true,
      summaryExcerpt:
          'Official 2025 Faculty of Education MJPAU committee paper and ratified minutes.',
    ),
    ArchivedCommitteePaperEntry(
      id: 'SEED-PGC-FTAS-06-2024',
      committee: CommitteeType.pgc,
      year: '2024',
      facultyCode: 'FTAS',
      facultyName: 'Faculty of Technology & Applied Sciences (FTAS)',
      cycleCode: 'PGC Cycle 06/2024',
      meetingRef: 'Bil. 06/2024',
      paperTitle: 'Kertas PGC FTAS (Bil. 06/2024) — Historic Signed PDF Bundle',
      minutesReference: 'MIN-PGC-FTAS-2024/06',
      meetingDate: '14 Jun 2024',
      statusLabel: 'Historic Archive · Locked (PDF)',
      fileName: 'KERTAS_PGC_FTAS_BIL_06_2024.pdf',
      fileSizeFormatted: '1.9 MB',
      totalCases: 5,
      archivedBy: 'Nor Munira Binti Mahmood',
      archivedAt: 'Historic Archive (2024)',
      isUploadedHistoric: true,
      summaryExcerpt:
          'Uploaded historic 2024 FTAS Postgraduate Committee paper & signed minutes in PDF format.',
    ),
  ];
}
