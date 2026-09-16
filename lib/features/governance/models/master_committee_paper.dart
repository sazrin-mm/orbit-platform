import 'package:flutter/material.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import 'governance_models.dart';

/// Category of institutional committee paper (Kategori Table)
enum MasterPaperCategory {
  keputusan,
  makluman,
  perbincangan;

  String get label {
    switch (this) {
      case MasterPaperCategory.keputusan:
        return 'UNTUK KEPUTUSAN (FOR DECISION)';
      case MasterPaperCategory.makluman:
        return 'UNTUK MAKLUMAN (FOR INFORMATION)';
      case MasterPaperCategory.perbincangan:
        return 'UNTUK PERBINCANGAN (FOR DISCUSSION)';
    }
  }

  String get shortLabel {
    switch (this) {
      case MasterPaperCategory.keputusan:
        return 'KEPUTUSAN';
      case MasterPaperCategory.makluman:
        return 'MAKLUMAN';
      case MasterPaperCategory.perbincangan:
        return 'PERBINCANGAN';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case MasterPaperCategory.keputusan:
        return OrbitBadgeVariant.primary;
      case MasterPaperCategory.makluman:
        return OrbitBadgeVariant.info;
      case MasterPaperCategory.perbincangan:
        return OrbitBadgeVariant.warning;
    }
  }
}

/// Official transaction section categories matching official OUM MJPAU paper
enum MasterPaperSectionType {
  pelantikanPenyelia,
  penambahanPenyelia,
  pertukaranPenyelia,
  pelantikanPenilaiPd,
  pelantikanPemeriksaViva,
  pelantikanPenilaiPemeriksa,
  custom;

  String get defaultCode => 'LAMPIRAN 1';

  /// Official PGC Presentation Agenda name (clean business title, not Lampiran letter)
  String get presentationAgendaTitle {
    switch (this) {
      case MasterPaperSectionType.pelantikanPenyelia:
        return 'Pelantikan Penyelia';
      case MasterPaperSectionType.penambahanPenyelia:
        return 'Penambahan Penyelia';
      case MasterPaperSectionType.pertukaranPenyelia:
        return 'Pertukaran Penyelia';
      case MasterPaperSectionType.pelantikanPenilaiPd:
        return 'Pelantikan Penilai';
      case MasterPaperSectionType.pelantikanPemeriksaViva:
        return 'Pelantikan Pemeriksa';
      case MasterPaperSectionType.pelantikanPenilaiPemeriksa:
        return 'Pelantikan Penilai & Pemeriksa';
      case MasterPaperSectionType.custom:
        return 'Permohonan Lain';
    }
  }

  String get titleMalay {
    switch (this) {
      case MasterPaperSectionType.pelantikanPenyelia:
        return 'PELANTIKAN PENYELIA';
      case MasterPaperSectionType.penambahanPenyelia:
        return 'PENAMBAHAN PENYELIA';
      case MasterPaperSectionType.pertukaranPenyelia:
        return 'PERTUKARAN PENYELIA (PGR02)';
      case MasterPaperSectionType.pelantikanPenilaiPd:
        return 'PELANTIKAN PENILAI (PROPOSAL DEFENSE)';
      case MasterPaperSectionType.pelantikanPemeriksaViva:
        return 'PELANTIKAN PEMERIKSA (VIVA VOCE)';
      case MasterPaperSectionType.pelantikanPenilaiPemeriksa:
        return 'PELANTIKAN PANEL PENILAI PROPOSAL DEFENCE DAN PEMERIKSA VIVA VOCE';
      case MasterPaperSectionType.custom:
        return 'PERMOHONAN KHAS / TADBIR URUS LAIN';
    }
  }

  String get titleEnglish {
    switch (this) {
      case MasterPaperSectionType.pelantikanPenyelia:
        return 'Appointment of Supervisors';
      case MasterPaperSectionType.penambahanPenyelia:
        return 'Addition of Supervisors';
      case MasterPaperSectionType.pertukaranPenyelia:
        return 'Change of Supervisors (PGR02)';
      case MasterPaperSectionType.pelantikanPenilaiPd:
        return 'Appointment of Assessors (Proposal Defense)';
      case MasterPaperSectionType.pelantikanPemeriksaViva:
        return 'Appointment of Examiners (Viva Voce)';
      case MasterPaperSectionType.pelantikanPenilaiPemeriksa:
        return 'Appointment of Proposal Defence Assessors and Viva Voce Examiners';
      case MasterPaperSectionType.custom:
        return 'Special Applications / Other Governance Matters';
    }
  }

  IconData get icon {
    switch (this) {
      case MasterPaperSectionType.pelantikanPenyelia:
        return Icons.person_add_alt_1_rounded;
      case MasterPaperSectionType.penambahanPenyelia:
        return Icons.group_add_rounded;
      case MasterPaperSectionType.pertukaranPenyelia:
        return Icons.published_with_changes_rounded;
      case MasterPaperSectionType.pelantikanPenilaiPd:
        return Icons.rate_review_rounded;
      case MasterPaperSectionType.pelantikanPemeriksaViva:
      case MasterPaperSectionType.pelantikanPenilaiPemeriksa:
        return Icons.school_rounded;
      case MasterPaperSectionType.custom:
        return Icons.folder_special_rounded;
    }
  }
}

/// A structured section in the Master Committee Paper Lampiran
class MasterPaperSection {
  const MasterPaperSection({
    required this.id,
    required this.code, // e.g. 'LAMPIRAN 1'
    required this.type,
    required this.title,
    required this.englishTitle,
    required this.cases,
  });

  final String id;
  final String code;
  final MasterPaperSectionType type;
  final String title;
  final String englishTitle;
  final List<GovernanceCase> cases;

  int get caseCount => cases.length;
  String get agendaTitle => type.presentationAgendaTitle;

  MasterPaperSection copyWith({
    String? id,
    String? code,
    MasterPaperSectionType? type,
    String? title,
    String? englishTitle,
    List<GovernanceCase>? cases,
  }) {
    return MasterPaperSection(
      id: id ?? this.id,
      code: code ?? this.code,
      type: type ?? this.type,
      title: title ?? this.title,
      englishTitle: englishTitle ?? this.englishTitle,
      cases: cases ?? this.cases,
    );
  }
}

/// Summary item in Section 3 of Main Paper
class MasterPaperCategorySummary {
  const MasterPaperCategorySummary({
    required this.categoryMalay,
    required this.categoryEnglish,
    required this.caseCount,
    required this.facultyBreakdown,
  });

  final String categoryMalay;
  final String categoryEnglish;
  final int caseCount;
  final String facultyBreakdown;
}

/// Consolidated Master Committee Paper model for PGC and MJPAU meetings.
class MasterCommitteePaper {
  const MasterCommitteePaper({
    required this.id,
    required this.committee,
    required this.cycleCode,
    required this.paperReference, // e.g. 'KERTAS PGC BIL. 09/2026'
    required this.category,
    required this.paperTitle,
    required this.objective,
    required this.background,
    required this.recommendation,
    required this.conclusion,
    required this.sections,
    required this.generatedDate,
    required this.version,
    required this.status,
    this.finalisedDate,
    this.finalisedBy,
    this.isLocked = false,
    this.versionHistory = const [],
    this.meetingDate = '28 September 2026',
    this.meetingVenue = 'Google Meet',
    this.chairPerson = 'Prof. Dr. Ahmad Zakaria (Dekan Fakulti Pendidikan)',
    this.secretariat = 'Encik Hafiz bin Yusof - OUM Graduate Centre',
    this.templateVersion = 'OUM-MJPAU-2026-V01',
    this.facultyName = 'Faculty of Education (FoE)',
    this.pgcCycleCode = 'PGC Cycle 09/2026',
    this.pgcMeetingDate = '28 September 2026',
    this.mjpauCycleCode = 'MJPAU Cycle 09/2026',
    this.mjpauMeetingDate = '15 Oktober 2026',
    this.presentMembers = const [],
    this.absentMembers = const [],
    this.secretariatMembers = const [],
  });

  final String id;
  final CommitteeType committee;
  final String cycleCode;
  final String paperReference;
  final MasterPaperCategory category;
  final String paperTitle;
  String get canonicalPaperTitle => paperTitle;
  final String objective;
  final String background;
  final String recommendation;
  final String conclusion;
  final List<MasterPaperSection> sections;
  final String generatedDate;
  final String version;
  final String status;
  final String? finalisedDate;
  final String? finalisedBy;
  final bool isLocked;
  final List<PaperVersionSnapshot> versionHistory;
  final String meetingDate;
  final String meetingVenue;
  final String chairPerson;
  final String secretariat;
  final String templateVersion;
  final String facultyName;
  final String pgcCycleCode;
  final String pgcMeetingDate;
  final String mjpauCycleCode;
  final String mjpauMeetingDate;
  final List<CommitteeMember> presentMembers;
  final List<CommitteeMember> absentMembers;
  final List<CommitteeMember> secretariatMembers;

  int get totalCases => sections.fold(0, (sum, s) => sum + s.caseCount);
  int get totalSections => sections.where((s) => s.caseCount > 0).length;

  /// Official Header title matching institutional MJPAU template
  String get headerMjpauText {
    final clean = GovernanceMeetingHelper.formatMeetingNumber(mjpauCycleCode).toUpperCase();
    return 'MESYUARAT JAWATANKUASA PENGURUSAN AKADEMIK UNIVERSITI ($clean)';
  }

  /// Official running footer matching institutional pattern
  String get runningFooterText {
    final num = GovernanceMeetingHelper.formatMeetingNumber(mjpauCycleCode);
    return 'Mesyuarat Jawatankuasa Pengurusan Akademik Universiti $num ($mjpauMeetingDate)';
  }

  List<MasterPaperCategorySummary> get categorySummaries {
    return sections.where((s) => s.caseCount > 0).map((sec) {
      return MasterPaperCategorySummary(
        categoryMalay: sec.title,
        categoryEnglish: sec.englishTitle,
        caseCount: sec.caseCount,
        facultyBreakdown: '$facultyName (${sec.caseCount})',
      );
    }).toList();
  }

  /// Creates a copy with specified fields overridden
  MasterCommitteePaper copyWith({
    String? id,
    CommitteeType? committee,
    String? cycleCode,
    String? paperReference,
    MasterPaperCategory? category,
    String? paperTitle,
    String? objective,
    String? background,
    String? recommendation,
    String? conclusion,
    List<MasterPaperSection>? sections,
    String? generatedDate,
    String? version,
    String? status,
    String? finalisedDate,
    String? finalisedBy,
    bool? isLocked,
    List<PaperVersionSnapshot>? versionHistory,
    String? meetingDate,
    String? meetingVenue,
    String? chairPerson,
    String? secretariat,
    String? templateVersion,
    String? facultyName,
    String? pgcCycleCode,
    String? pgcMeetingDate,
    String? mjpauCycleCode,
    String? mjpauMeetingDate,
    List<CommitteeMember>? presentMembers,
    List<CommitteeMember>? absentMembers,
    List<CommitteeMember>? secretariatMembers,
  }) {
    return MasterCommitteePaper(
      id: id ?? this.id,
      committee: committee ?? this.committee,
      cycleCode: cycleCode ?? this.cycleCode,
      paperReference: paperReference ?? this.paperReference,
      category: category ?? this.category,
      paperTitle: paperTitle ?? this.paperTitle,
      objective: objective ?? this.objective,
      background: background ?? this.background,
      recommendation: recommendation ?? this.recommendation,
      conclusion: conclusion ?? this.conclusion,
      sections: sections ?? this.sections,
      generatedDate: generatedDate ?? this.generatedDate,
      version: version ?? this.version,
      status: status ?? this.status,
      finalisedDate: finalisedDate ?? this.finalisedDate,
      finalisedBy: finalisedBy ?? this.finalisedBy,
      isLocked: isLocked ?? this.isLocked,
      versionHistory: versionHistory ?? this.versionHistory,
      meetingDate: meetingDate ?? this.meetingDate,
      meetingVenue: meetingVenue ?? this.meetingVenue,
      chairPerson: chairPerson ?? this.chairPerson,
      secretariat: secretariat ?? this.secretariat,
      templateVersion: templateVersion ?? this.templateVersion,
      facultyName: facultyName ?? this.facultyName,
      pgcCycleCode: pgcCycleCode ?? this.pgcCycleCode,
      pgcMeetingDate: pgcMeetingDate ?? this.pgcMeetingDate,
      mjpauCycleCode: mjpauCycleCode ?? this.mjpauCycleCode,
      mjpauMeetingDate: mjpauMeetingDate ?? this.mjpauMeetingDate,
      presentMembers: presentMembers ?? this.presentMembers,
      absentMembers: absentMembers ?? this.absentMembers,
      secretariatMembers: secretariatMembers ?? this.secretariatMembers,
    );
  }

  /// Compile / consolidate all cases from a committee cycle into the official Master Committee Paper
  static MasterCommitteePaper compile({
    required CommitteeType committee,
    required String cycleCode,
    required List<GovernanceCase> sourceCases,
    String version = 'V01',
    bool isLocked = false,
    String? finalisedDate,
    String? finalisedBy,
    List<PaperVersionSnapshot> history = const [],
    String facultyName = 'Faculty of Education (FoE)',
    List<CommitteeMember>? presentMembers,
    List<CommitteeMember>? absentMembers,
    List<CommitteeMember>? secretariatMembers,
  }) {
    // 1. Group cases into canonical transaction sections
    final apptCases = <GovernanceCase>[];
    final addCases = <GovernanceCase>[];
    final changeCases = <GovernanceCase>[];
    final pdCases = <GovernanceCase>[];
    final vivaCases = <GovernanceCase>[];
    final otherCases = <GovernanceCase>[];

    for (final c in sourceCases) {
      final typeLower = c.applicationType.toLowerCase();
      if (typeLower.contains('change') || typeLower.contains('pgr02') || typeLower.contains('pertukaran')) {
        changeCases.add(c);
      } else if (typeLower.contains('proposal defence') || typeLower.contains('pd') || typeLower.contains('pgr12-1') || typeLower.contains('pgr03') || typeLower.contains('penilai')) {
        pdCases.add(c);
      } else if (typeLower.contains('viva') || typeLower.contains('pgr12-2') || typeLower.contains('pgr04') || typeLower.contains('pemeriksa')) {
        vivaCases.add(c);
      } else if (typeLower.contains('co-supervisor') || typeLower.contains('penambahan') || typeLower.contains('bersama')) {
        addCases.add(c);
      } else if (typeLower.contains('nomination') || typeLower.contains('pgr01') || typeLower.contains('appointment') || typeLower.contains('pelantikan')) {
        apptCases.add(c);
      } else {
        otherCases.add(c);
      }
    }

    final sections = <MasterPaperSection>[
      if (apptCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_pelantikan',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.pelantikanPenyelia,
          title: MasterPaperSectionType.pelantikanPenyelia.titleMalay,
          englishTitle: MasterPaperSectionType.pelantikanPenyelia.titleEnglish,
          cases: apptCases,
        ),
      if (addCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_penambahan',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.penambahanPenyelia,
          title: MasterPaperSectionType.penambahanPenyelia.titleMalay,
          englishTitle: MasterPaperSectionType.penambahanPenyelia.titleEnglish,
          cases: addCases,
        ),
      if (changeCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_pertukaran',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.pertukaranPenyelia,
          title: MasterPaperSectionType.pertukaranPenyelia.titleMalay,
          englishTitle: MasterPaperSectionType.pertukaranPenyelia.titleEnglish,
          cases: changeCases,
        ),
      if (pdCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_penilai_pd',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.pelantikanPenilaiPd,
          title: MasterPaperSectionType.pelantikanPenilaiPd.titleMalay,
          englishTitle: MasterPaperSectionType.pelantikanPenilaiPd.titleEnglish,
          cases: pdCases,
        ),
      if (vivaCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_pemeriksa_viva',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.pelantikanPemeriksaViva,
          title: MasterPaperSectionType.pelantikanPemeriksaViva.titleMalay,
          englishTitle: MasterPaperSectionType.pelantikanPemeriksaViva.titleEnglish,
          cases: vivaCases,
        ),
      if (otherCases.isNotEmpty)
        MasterPaperSection(
          id: 'sec_other',
          code: 'LAMPIRAN 1',
          type: MasterPaperSectionType.custom,
          title: MasterPaperSectionType.custom.titleMalay,
          englishTitle: MasterPaperSectionType.custom.titleEnglish,
          cases: otherCases,
        ),
    ];

    final isPgc = committee == CommitteeType.pgc;
    final shortFaculty = OrbitFaculty.shortName(facultyName);
    final meetingNum = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);
    final paperRef = isPgc
        ? GovernanceMeetingHelper.formatPgcPaperReference(cycleCode, facultyCode: shortFaculty)
        : GovernanceMeetingHelper.formatFacultyPaperReference(cycleCode, facultyCode: shortFaculty);
    final pgcCycleStr = isPgc ? meetingNum : 'Bil. 09/2026';
    final pgcMeetingDateStr = '28 September 2026';
    final mjpauCycleStr = isPgc ? 'Bil. 09/2026' : meetingNum;
    final mjpauMeetingDateStr = '15 Oktober 2026';

    // Unique programme list from active cases (e.g. Doctor of Education and Doctor of Philosophy (Education))
    final programmes = sourceCases.map((c) => c.programme).toSet().toList()..sort();
    final programmeNamesOfficial = programmes.isNotEmpty
        ? programmes.join(' dan ')
        : 'Doctor of Education dan Doctor of Philosophy (Education)';

    // LOCKED OFFICIAL OUM MJPAU TEMPLATE WORDING (REVISION 04A)
    final officialTitle =
        'PELANTIKAN PENYELIA, PENILAI DAN PEMERIKSA BAGI PELAJAR PROGRAM ${programmeNamesOfficial.toUpperCase()}';

    // 1. Objektif - Exact Mail-Merge Locked Pattern
    final lockedObjective =
        'Kertas ini bertujuan untuk mendapatkan pengesahan dari ahli-ahli mesyuarat berhubung pelantikan penyelia, penilai dan pemeriksa bagi program $programmeNamesOfficial.';

    // 2. Kandungan - Exact Mail-Merge Locked Pattern
    final lockedBackground =
        'Mesyuarat Jawatankuasa Akademik Pascasiswazah yang telah diadakan pada $pgcMeetingDateStr telah meneliti dan memperakukan pelantikan penyelia, penilai dan pemeriksa bagi pelajar $programmeNamesOfficial seperti senarai pada Lampiran 1.';

    final lockedRecommendation =
        'Ahli Jawatankuasa adalah dimohon untuk meneliti dan meluluskan cadangan pelantikan penyelia, pertukaran penyelia, serta pelantikan panel penilai dan pemeriksa bagi calon yang dinamakan.';

    // 3. Penutup - Exact Mail-Merge Locked Pattern
    final lockedClosing =
        'Sehubungan dengan itu, pengesahan MJPAU adalah diperlukan untuk pelantikan penyelia, penilai dan pemeriksa bagi program $programmeNamesOfficial seperti senarai pada Lampiran 1.';

    // Default Faculty PGC Attendance list
    final defaultPresent = presentMembers ??
        const [
          CommitteeMember(name: 'Prof. Dr. Ahmad Zakaria', role: 'Pengerusi', isChairperson: true, designation: 'Professor & Dean', faculty: 'Faculty of Education (FoE)'),
          CommitteeMember(name: 'Assoc. Prof. Dr. Siti Mariam binti Abdullah', role: 'Penyelaras Program Pascasiswazah', designation: 'Associate Professor', faculty: 'Faculty of Education (FoE)'),
          CommitteeMember(name: 'Dr. Wong Mei Yee', role: 'Pensyarah Kanan (Pendidikan)', designation: 'Senior Lecturer', faculty: 'Faculty of Education (FoE)'),
          CommitteeMember(name: 'Dr. Noraini binti Yusof', role: 'Pensyarah Kanan (Kurikulum)', designation: 'Senior Lecturer', faculty: 'Faculty of Education (FoE)'),
          CommitteeMember(name: 'Dr. Ramesh a/l Krishnan', role: 'Pensyarah Kanan (Teknologi Pendidikan)', designation: 'Senior Lecturer', faculty: 'Faculty of Education (FoE)'),
        ];

    final defaultAbsent = absentMembers ??
        const [
          CommitteeMember(name: 'Prof. Madya Dr. Zulkifli bin Ismail', role: 'Ahli Jawatankuasa (Cuti Sabatikal Perubatan)', isPresent: false, designation: 'Associate Professor', faculty: 'Faculty of Education (FoE)'),
        ];

    final defaultSecretariat = secretariatMembers ??
        const [
          CommitteeMember(name: 'Encik Hafiz bin Yusof', role: 'Pegawai Eksekutif', isSecretariat: true, designation: 'OUM Graduate Centre', faculty: 'OUM Graduate Centre'),
          CommitteeMember(name: 'Puan Noraini binti Ramli', role: 'Penolong Pegawai Tadbir', isSecretariat: true, designation: 'OUM Graduate Centre', faculty: 'OUM Graduate Centre'),
        ];

    return MasterCommitteePaper(
      id: '${committee.name}_${facultyName.replaceAll(RegExp(r"[^a-zA-Z0-9]"), "_").toLowerCase()}_${cycleCode.replaceAll(RegExp(r"[^a-zA-Z0-9]"), "_").toLowerCase()}',
      committee: committee,
      cycleCode: cycleCode,
      paperReference: paperRef,
      category: MasterPaperCategory.keputusan,
      paperTitle: officialTitle,
      objective: lockedObjective,
      background: lockedBackground,
      recommendation: lockedRecommendation,
      conclusion: lockedClosing,
      sections: sections,
      generatedDate: '26 Sep 2026',
      version: version,
      status: isLocked ? 'Finalised' : 'Draft',
      finalisedDate: finalisedDate,
      finalisedBy: finalisedBy,
      isLocked: isLocked,
      versionHistory: history,
      meetingDate: isPgc ? pgcMeetingDateStr : mjpauMeetingDateStr,
      meetingVenue: 'Google Meet',
      chairPerson: isPgc
          ? 'Prof. Dr. Ahmad Zakaria (Dekan Fakulti Pendidikan)'
          : 'Prof. Dato’ Dr. Mansor Fadzil (Timbalan Naib Canselor)',
      secretariat: isPgc
          ? 'Encik Hafiz bin Yusof - OUM Graduate Centre'
          : 'Puan Roslina binti Mansor - OUM Graduate Centre',
      templateVersion: 'OUM-MJPAU-2026-V01',
      facultyName: facultyName,
      pgcCycleCode: pgcCycleStr,
      pgcMeetingDate: pgcMeetingDateStr,
      mjpauCycleCode: mjpauCycleStr,
      mjpauMeetingDate: mjpauMeetingDateStr,
      presentMembers: defaultPresent,
      absentMembers: defaultAbsent,
      secretariatMembers: defaultSecretariat,
    );
  }
}
