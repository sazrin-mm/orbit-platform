import '../models/programme_models.dart';

/// Canonical Academic Programme Registry for ORBIT.
///
/// Derived authoritatively from PROGRAMS BY FACULTY.xlsx and ORBIT_CANONICAL_REFERENCE.md.
/// Contains exactly thirty-four (34) official programmes:
/// - 11 Doctoral Programmes (Level 6)
/// - 23 Master & Postgraduate Diploma Programmes (Level 5)
class ProgrammeRegistry {
  const ProgrammeRegistry._();

  // ===========================================================================
  // LEVEL 6: DOCTORAL PROGRAMMES (11)
  // ===========================================================================

  static const Programme dba = Programme(
    programmeId: 'PRG-DBA',
    canonicalProgrammeCode: 'DBA',
    displayProgrammeCode: 'DBA',
    programmeName: 'Doctor of Business Administration',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FBM',
  );

  static const Programme phdBa = Programme(
    programmeId: 'PRG-PHD-BA',
    canonicalProgrammeCode: 'PHD(BA)',
    displayProgrammeCode: 'PHD (BA)',
    programmeName: 'Doctor of Philosophy (Business Administration)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FBM',
  );

  static const Programme phdArts = Programme(
    programmeId: 'PRG-PHD-ARTS',
    canonicalProgrammeCode: 'PHD(ARTS)',
    displayProgrammeCode: 'PHD (ARTS)',
    programmeName: 'Doctor of Philosophy (Arts)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme phdArts220 = Programme(
    programmeId: 'PRG-PHD-ARTS-220',
    canonicalProgrammeCode: 'PHD(ARTS)-220',
    displayProgrammeCode: 'PHD (ARTS)-220',
    programmeName: 'Doctor of Philosophy (Arts) - Stream 220',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme phdArts310 = Programme(
    programmeId: 'PRG-PHD-ARTS-310',
    canonicalProgrammeCode: 'PHD(ARTS)-310',
    displayProgrammeCode: 'PHD (ARTS)-310',
    programmeName: 'Doctor of Philosophy (Arts) - Stream 310',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme edd = Programme(
    programmeId: 'PRG-EDD',
    canonicalProgrammeCode: 'EDD',
    displayProgrammeCode: 'EDD',
    programmeName: 'Doctor of Education',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme phdEdu = Programme(
    programmeId: 'PRG-PHD-EDU',
    canonicalProgrammeCode: 'PHD(EDU)',
    displayProgrammeCode: 'PHD (EDU)',
    programmeName: 'Doctor of Philosophy (Education)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme phdEce = Programme(
    programmeId: 'PRG-PHD-ECE',
    canonicalProgrammeCode: 'PHD(ECE)',
    displayProgrammeCode: 'PHD (ECE)',
    programmeName: 'Doctor of Philosophy (Early Childhood Education)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme dn = Programme(
    programmeId: 'PRG-DN',
    canonicalProgrammeCode: 'DN',
    displayProgrammeCode: 'DN',
    programmeName: 'Doctor of Nursing',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme phdSc = Programme(
    programmeId: 'PRG-PHD-SC',
    canonicalProgrammeCode: 'PHD(SC)',
    displayProgrammeCode: 'PHD (SC)',
    programmeName: 'Doctor of Philosophy (Science)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme phdIt = Programme(
    programmeId: 'PRG-PHD-IT',
    canonicalProgrammeCode: 'PHD(IT)',
    displayProgrammeCode: 'PHD (IT)',
    programmeName: 'Doctor of Philosophy (Information Technology)',
    programmeLevelCode: 6,
    owningFacultyId: 'FAC-FCA',
  );

  // ===========================================================================
  // LEVEL 5: MASTER & POSTGRADUATE DIPLOMA PROGRAMMES (23)
  // ===========================================================================

  static const Programme mba = Programme(
    programmeId: 'PRG-MBA',
    canonicalProgrammeCode: 'MBA',
    displayProgrammeCode: 'MBA',
    programmeName: 'Master of Business Administration',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FBM',
  );

  static const Programme mm = Programme(
    programmeId: 'PRG-MM',
    canonicalProgrammeCode: 'MM',
    displayProgrammeCode: 'MM',
    programmeName: 'Master of Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FBM',
  );

  static const Programme mhrm = Programme(
    programmeId: 'PRG-MHRM',
    canonicalProgrammeCode: 'MHRM',
    displayProgrammeCode: 'MHRM',
    programmeName: 'Master of Human Resource Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FBM',
  );

  static const Programme mcc = Programme(
    programmeId: 'PRG-MCC',
    canonicalProgrammeCode: 'MCC',
    displayProgrammeCode: 'MCC',
    programmeName: 'Master of Corporate Communication',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme mest = Programme(
    programmeId: 'PRG-MEST',
    canonicalProgrammeCode: 'MEST',
    displayProgrammeCode: 'MEST',
    programmeName: 'Master of English Studies',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme mist = Programme(
    programmeId: 'PRG-MIST',
    canonicalProgrammeCode: 'MIST',
    displayProgrammeCode: 'MIST',
    programmeName: 'Master of Islamic Studies',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme mc = Programme(
    programmeId: 'PRG-MC',
    canonicalProgrammeCode: 'MC',
    displayProgrammeCode: 'MC',
    programmeName: 'Master of Counselling',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme mpsy = Programme(
    programmeId: 'PRG-MPSY',
    canonicalProgrammeCode: 'MPSY',
    displayProgrammeCode: 'MPSY',
    programmeName: 'Master of Psychology',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FSSH',
  );

  static const Programme pgdt = Programme(
    programmeId: 'PRG-PGDT',
    canonicalProgrammeCode: 'PGDT',
    displayProgrammeCode: 'PGDT',
    programmeName: 'Postgraduate Diploma in Teaching',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme med = Programme(
    programmeId: 'PRG-MED',
    canonicalProgrammeCode: 'MEd',
    displayProgrammeCode: 'MEd',
    programmeName: 'Master of Education',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme midt = Programme(
    programmeId: 'PRG-MIDT',
    canonicalProgrammeCode: 'MIDT',
    displayProgrammeCode: 'MIDT',
    programmeName: 'Master of Instructional Design and Technology',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme spbm = Programme(
    programmeId: 'PRG-SPBM',
    canonicalProgrammeCode: 'SPBM',
    displayProgrammeCode: 'SPBM',
    programmeName: 'Sarjana Pendidikan Bahasa Melayu',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme mtesl = Programme(
    programmeId: 'PRG-MTESL',
    canonicalProgrammeCode: 'MTESL',
    displayProgrammeCode: 'MTESL',
    programmeName: 'Master of Education in Teaching English as a Second Language',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme meche = Programme(
    programmeId: 'PRG-MECHE',
    canonicalProgrammeCode: 'MECHE',
    displayProgrammeCode: 'MECHE',
    programmeName: 'Master of Early Childhood Education',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FoE',
  );

  static const Programme mfm = Programme(
    programmeId: 'PRG-MFM',
    canonicalProgrammeCode: 'MFM',
    displayProgrammeCode: 'MFM',
    programmeName: 'Master of Facility Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme moshrm = Programme(
    programmeId: 'PRG-MOSHRM',
    canonicalProgrammeCode: 'MOSHRM',
    displayProgrammeCode: 'MOSHRM',
    programmeName: 'Master of Occupational Safety and Health Risk Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme mqm = Programme(
    programmeId: 'PRG-MQM',
    canonicalProgrammeCode: 'MQM',
    displayProgrammeCode: 'MQM',
    programmeName: 'Master of Quality Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme mpm = Programme(
    programmeId: 'PRG-MPM',
    canonicalProgrammeCode: 'MPM',
    displayProgrammeCode: 'MPM',
    programmeName: 'Master of Project Management',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme mhs = Programme(
    programmeId: 'PRG-MHS',
    canonicalProgrammeCode: 'MHS',
    displayProgrammeCode: 'MHS',
    programmeName: 'Master of Health Sciences',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme mn = Programme(
    programmeId: 'PRG-MN',
    canonicalProgrammeCode: 'MN',
    displayProgrammeCode: 'MN',
    programmeName: 'Master of Nursing',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FTAS',
  );

  static const Programme mit = Programme(
    programmeId: 'PRG-MIT',
    canonicalProgrammeCode: 'MIT',
    displayProgrammeCode: 'MIT',
    programmeName: 'Master of Information Technology',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FCA',
  );

  static const Programme mmc = Programme(
    programmeId: 'PRG-MMC',
    canonicalProgrammeCode: 'MMC',
    displayProgrammeCode: 'MMC',
    programmeName: 'Master of Multimedia Communication',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FCA',
  );

  static const Programme mds = Programme(
    programmeId: 'PRG-MDS',
    canonicalProgrammeCode: 'MDS',
    displayProgrammeCode: 'MDS',
    programmeName: 'Master in Data Science',
    programmeLevelCode: 5,
    owningFacultyId: 'FAC-FCA',
  );

  // ===========================================================================
  // AGGREGATIONS & LOOKUPS
  // ===========================================================================

  static const List<Programme> doctoralProgrammes = [
    dba,
    phdBa,
    phdArts,
    phdArts220,
    phdArts310,
    edd,
    phdEdu,
    phdEce,
    dn,
    phdSc,
    phdIt,
  ];

  static const List<Programme> masterProgrammes = [
    mba,
    mm,
    mhrm,
    mcc,
    mest,
    mist,
    mc,
    mpsy,
    pgdt,
    med,
    midt,
    spbm,
    mtesl,
    meche,
    mfm,
    moshrm,
    mqm,
    mpm,
    mhs,
    mn,
    mit,
    mmc,
    mds,
  ];

  static const List<Programme> all = [
    ...doctoralProgrammes,
    ...masterProgrammes,
  ];

  static Programme? getById(String programmeId) {
    final clean = programmeId.trim().toUpperCase();
    for (final p in all) {
      if (p.programmeId.toUpperCase() == clean) return p;
    }
    return null;
  }

  static Programme? getByCode(String code) {
    final normalized = Programme.normalizeCode(code);
    for (final p in all) {
      if (p.canonicalProgrammeCode.toUpperCase() == normalized.toUpperCase() ||
          p.displayProgrammeCode.toUpperCase() == code.trim().toUpperCase()) {
        return p;
      }
    }
    return null;
  }

  static List<Programme> getByFacultyId(String facultyId) {
    final clean = facultyId.trim().toUpperCase();
    return all.where((p) => p.owningFacultyId.toUpperCase() == clean).toList();
  }

  static List<Programme> getByLevel(int levelCode) {
    return all.where((p) => p.programmeLevelCode == levelCode).toList();
  }

  static int get totalCount => all.length;
  static int get doctoralCount => doctoralProgrammes.length;
  static int get masterCount => masterProgrammes.length;

  /// Resolves an alias, raw programme code, or full programme title to its canonical Programme.
  /// Returns null if the alias does not map to any verified canonical programme in the registry
  /// (e.g. unverified/contradictory records like 'Doctor of Philosophy (Engineering)').
  static Programme? resolveProgramme(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return null;

    // 1. Direct ID match (e.g. 'PRG-PHD-IT')
    final byId = getById(clean);
    if (byId != null) return byId;

    // 2. Direct code match (canonical or display, e.g. 'PHD(IT)', 'PHD (IT)')
    final byCode = getByCode(clean);
    if (byCode != null) return byCode;

    // 3. Exact full name match (case-insensitive)
    for (final p in all) {
      if (p.programmeName.toUpperCase() == clean.toUpperCase()) {
        return p;
      }
    }

    // 4. Known aliases & abbreviations
    final lower = clean.toLowerCase();
    if (lower.contains('information technology') || lower == 'phd (it)' || lower == 'phd(it)') {
      return phdIt;
    }
    if ((lower.contains('science') && !lower.contains('social') && !lower.contains('applied') && !lower.contains('data')) || lower == 'phd(sc)') {
      return phdSc;
    }
    if (lower.contains('nursing') || lower == 'dn') {
      return dn;
    }
    if (lower.contains('business administration') || lower == 'dba' || lower == 'phd (ba)' || lower == 'phd(ba)') {
      if (lower.contains('dba') || lower.contains('doctor of business administration')) {
        return dba;
      }
      return phdBa;
    }
    if (lower.contains('education') || lower == 'edd' || lower == 'phd (edu)' || lower == 'phd(edu)') {
      if (lower.contains('edd') || lower.contains('doctor of education')) {
        return edd;
      }
      return phdEdu;
    }
    if (lower.contains('early childhood') || lower == 'phd (ece)' || lower == 'phd(ece)') {
      return phdEce;
    }
    if (lower.contains('social sciences') || lower == 'phd (socsci)') {
      return phdArts;
    }
    if (lower.contains('arts') || lower == 'phd (arts)') {
      if (lower.contains('220')) return phdArts220;
      if (lower.contains('310')) return phdArts310;
      return phdArts;
    }

    return null;
  }
}
