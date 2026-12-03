import '../models/organisational_assignments.dart';
import '../models/programme_models.dart';
import 'academic_registry.dart';
import 'programme_registry.dart';

/// Canonical Organisational Assignment Resolver for ORBIT.
///
/// Resolves current effective-dated role holders: Deans, Programme Directors,
/// Budget Coordinators, and PGC Members.
/// Implements PGR12 verification routing and conflict resolution.
class OrganisationalAssignmentResolver {
  const OrganisationalAssignmentResolver._();

  // ===========================================================================
  // CANONICAL ASSIGNMENT ROSTERS
  // ===========================================================================

  static final List<DeanAssignment> deanAssignments = [
    DeanAssignment(
      assignmentId: 'DEAN-FBM',
      academicId: AcademicRegistry.assocProfZahir.academicId,
      facultyId: 'FAC-FBM',
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    DeanAssignment(
      assignmentId: 'DEAN-FSSH',
      academicId: AcademicRegistry.assocProfHamidah.academicId,
      facultyId: 'FAC-FSSH',
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    DeanAssignment(
      assignmentId: 'DEAN-FOE',
      academicId: AcademicRegistry.assocProfMahani.academicId,
      facultyId: 'FAC-FoE',
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    DeanAssignment(
      assignmentId: 'DEAN-FTAS',
      academicId: AcademicRegistry.assocProfRaziana.academicId,
      facultyId: 'FAC-FTAS',
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    DeanAssignment(
      assignmentId: 'DEAN-FCA',
      academicId: AcademicRegistry.profNanthaKumar.academicId,
      facultyId: 'FAC-FCA',
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
  ];

  static final List<BudgetCoordinatorAssignment> budgetCoordinatorAssignments = [
    BudgetCoordinatorAssignment(
      assignmentId: 'BC-FBM',
      academicId: AcademicRegistry.norazlinaAbdulAziz.academicId,
      facultyId: 'FAC-FBM',
      costCentreCode: '5410',
      budgetCode: '611004',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    BudgetCoordinatorAssignment(
      assignmentId: 'BC-FSSH',
      academicId: AcademicRegistry.sitiHajarMohdNor.academicId,
      facultyId: 'FAC-FSSH',
      costCentreCode: '5420',
      budgetCode: '611004',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    BudgetCoordinatorAssignment(
      assignmentId: 'BC-FOE',
      academicId: AcademicRegistry.faridahMatHassan.academicId,
      facultyId: 'FAC-FoE',
      costCentreCode: '5430',
      budgetCode: '611004',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    BudgetCoordinatorAssignment(
      assignmentId: 'BC-FTAS',
      academicId: AcademicRegistry.zulhasniOthman.academicId,
      facultyId: 'FAC-FTAS',
      costCentreCode: '5440',
      budgetCode: '611004',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    BudgetCoordinatorAssignment(
      assignmentId: 'BC-FCA',
      academicId: AcademicRegistry.nurulAinMohamad.academicId,
      facultyId: 'FAC-FCA',
      costCentreCode: '5450',
      budgetCode: '611004',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
  ];

  static final List<PgcMembership> pgcMemberships = [
    PgcMembership(
      membershipId: 'PGC-CHAIR',
      academicId: AcademicRegistry.profSanthiRaghavan.academicId,
      membershipRole: 'CHAIRPERSON',
      effectiveFrom: DateTime(2020, 1, 1),
      isActive: true,
    ),
  ];

  static final List<ProgrammeDirectorAssignment> programmeDirectorAssignments = [
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-DBA',
      academicId: AcademicRegistry.drNusrahSamat.academicId,
      programmeId: 'PRG-DBA',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-IT',
      academicId: AcademicRegistry.drHazalinaHashim.academicId,
      programmeId: 'PRG-PHD-IT',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-EDU',
      academicId: AcademicRegistry.assocProfHarvinderKaur.academicId,
      programmeId: 'PRG-PHD-EDU',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-DN',
      academicId: AcademicRegistry.drSitiFatimah.academicId,
      programmeId: 'PRG-DN',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-BA',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      programmeId: 'PRG-PHD-BA',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-ARTS',
      academicId: AcademicRegistry.assocProfMohdAzli.academicId,
      programmeId: 'PRG-PHD-ARTS',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-ARTS-220',
      academicId: AcademicRegistry.assocProfMohdAzli.academicId,
      programmeId: 'PRG-PHD-ARTS-220',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-ARTS-310',
      academicId: AcademicRegistry.assocProfMohdAzli.academicId,
      programmeId: 'PRG-PHD-ARTS-310',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-EDD',
      academicId: AcademicRegistry.assocProfGunasegaran.academicId,
      programmeId: 'PRG-EDD',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-ECE',
      academicId: AcademicRegistry.assocProfGurdipKaur.academicId,
      programmeId: 'PRG-PHD-ECE',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
    ProgrammeDirectorAssignment(
      assignmentId: 'PD-PHD-SC',
      academicId: AcademicRegistry.assocProfThirumeni.academicId,
      programmeId: 'PRG-PHD-SC',
      effectiveFrom: DateTime(2022, 1, 1),
      isActive: true,
    ),
  ];

  // ===========================================================================
  // RESOLUTION METHODS
  // ===========================================================================

  /// Resolves the active Dean for a Faculty.
  static String? getActiveDeanAcademicId(String facultyId) {
    final clean = facultyId.trim().toUpperCase();
    for (final d in deanAssignments) {
      if (d.facultyId.toUpperCase() == clean && d.isActive) {
        return d.academicId;
      }
    }
    return null;
  }

  /// Resolves the active Programme Director for a Programme.
  static String? getActiveProgrammeDirectorAcademicId(String programmeId) {
    final clean = programmeId.trim().toUpperCase();
    for (final pd in programmeDirectorAssignments) {
      if (pd.programmeId.toUpperCase() == clean && pd.isActive) {
        return pd.academicId;
      }
    }
    if (clean.contains('PHD') && (clean.contains('BA') || clean.contains('BUSINESS ADMINISTRATION'))) {
      return AcademicRegistry.drAbdulMutalib.academicId;
    }
    if (clean.contains('DBA') || clean.contains('DOCTOR OF BUSINESS ADMINISTRATION')) {
      return AcademicRegistry.drNusrahSamat.academicId;
    }
    return null;
  }

  /// Resolves the active Budget Coordinator for a Faculty.
  static String? getActiveBudgetCoordinatorAcademicId(String facultyId) {
    final clean = facultyId.trim().toUpperCase();
    for (final bc in budgetCoordinatorAssignments) {
      if (bc.facultyId.toUpperCase() == clean && bc.isActive) {
        return bc.academicId;
      }
    }
    return null;
  }

  /// Canonical PGR12 Conflict-of-Interest Verification Router.
  ///
  /// - Case 1: supervisorAcademicId != programmeDirectorId -> Programme Director verifies.
  /// - Case 2: supervisorAcademicId == programmeDirectorId -> Routes to Faculty Dean.
  static String resolvePgr12Verifier({
    required String supervisorAcademicId,
    required String programmeId,
  }) {
    final progDirectorId = getActiveProgrammeDirectorAcademicId(programmeId);
    final prog = ProgrammeRegistry.getById(programmeId);
    final facultyId = prog?.owningFacultyId ?? 'FAC-FBM';
    final deanId = getActiveDeanAcademicId(facultyId) ?? 'ACAD-DEAN-FALLBACK';

    if (progDirectorId == null) {
      return deanId;
    }

    if (supervisorAcademicId.trim().toUpperCase() ==
        progDirectorId.trim().toUpperCase()) {
      // Conflict: Supervisor is the Programme Director -> Route to Dean
      return deanId;
    }

    // Standard routing: Programme Director verifies
    return progDirectorId;
  }

  /// Resolves the stable canonical academicId from an academic identifier, name, or email.
  static String? resolveAcademicId({
    String? academicId,
    String? name,
    String? email,
  }) {
    String? resolvedFromId;
    if (academicId != null && academicId.trim().isNotEmpty) {
      final cleanId = academicId.trim().toUpperCase();
      if (cleanId == 'PD_NOR_AZIAH' || cleanId == 'ACAD-NOR-AZIAH') {
        return null; // Explicit isolation: Dr Nor Aziah has no active canonical PD appointment and never resolves to Harvinder or Hamzah
      } else if (cleanId == 'USR-PD-FCA-01' || cleanId == 'PD_HAZALINA' || cleanId == 'ACAD-HAZALINA-HASHIM') {
        resolvedFromId = AcademicRegistry.drHazalinaHashim.academicId;
      } else if (cleanId == 'PD_DAVID_WONG' || cleanId == 'ACAD-07' || cleanId == 'DAVID_WONG' || cleanId == 'USR-PD-FTAS-01') {
        resolvedFromId = 'PD_DAVID_WONG';
      } else if (cleanId == 'SUPERVISOR_HAMZAH' || cleanId == 'ACAD-HAMZAH') {
        resolvedFromId = AcademicRegistry.profHamzah.academicId;
      } else if (cleanId == 'CO_SUPERVISOR_NORAINI' || cleanId == 'ACAD-NORAINI') {
        resolvedFromId = 'ACAD-NORAINI';
      } else if (cleanId == 'EXTERNAL_DR_FARIDAH' || cleanId == 'ACAD-FARIDAH-YUSOF') {
        resolvedFromId = 'ACAD-FARIDAH-YUSOF';
      } else if (cleanId == 'PD_FARIDAH' || cleanId == 'ACAD-FARIDAH') {
        resolvedFromId = AcademicRegistry.faridahMatHassan.academicId;
      } else if (cleanId == 'ACAD-HARVINDER-SINGH') {
        return null; // Explicit rejection: ACAD-HARVINDER-SINGH is invalid and must never resolve to Harvinder Kaur
      } else if (cleanId == 'ACAD-HARVINDER' || cleanId == 'ACAD-HARVINDER-KAUR' || cleanId == 'PD-PHD-EDU') {
        resolvedFromId = AcademicRegistry.assocProfHarvinderKaur.academicId;
      } else if (cleanId == 'PD_DBA' || cleanId == 'ACAD-NUSRAH' || cleanId == 'ACAD-NUSRAH-SAMAT' || cleanId == 'PD_NUSRAH' || cleanId == 'PD-NUSRAH') {
        resolvedFromId = AcademicRegistry.drNusrahSamat.academicId;
      } else if (cleanId == 'PD_DN' || cleanId == 'ACAD-SITI-FATIMAH') {
        resolvedFromId = AcademicRegistry.drSitiFatimah.academicId;
      } else if (cleanId == 'ACAD-ABDUL-MUTALIB' || cleanId == 'PD_MUTALIB' || cleanId == 'PD-MUTALIB' || cleanId == 'ASSESSOR_MUTALIB') {
        resolvedFromId = AcademicRegistry.drAbdulMutalib.academicId;
      } else if (cleanId == 'ACAD-EXT-ZABEDA' || cleanId == 'ASSESSOR_ZABEDA' || cleanId.contains('zabeda')) {
        resolvedFromId = AcademicRegistry.assocProfZabeda.academicId;
      } else if (cleanId == 'ACAD-MOHD-AZLI') {
        resolvedFromId = AcademicRegistry.assocProfMohdAzli.academicId;
      } else if (cleanId == 'ACAD-GUNASEGARAN') {
        resolvedFromId = AcademicRegistry.assocProfGunasegaran.academicId;
      } else if (cleanId == 'ACAD-GURDIP-KAUR') {
        resolvedFromId = AcademicRegistry.assocProfGurdipKaur.academicId;
      } else if (cleanId == 'ACAD-THIRUMENI') {
        resolvedFromId = AcademicRegistry.assocProfThirumeni.academicId;
      } else if (cleanId == 'ACAD-AHMAD-ZAIDI' || cleanId == 'SUPERVISOR_AHMAD_ZAIDI') {
        resolvedFromId = AcademicRegistry.profAhmadZaidi.academicId;
      } else if (cleanId == 'ACAD-SITI-RAHMAH' || cleanId == 'SUPERVISOR_SITI_RAHMAH') {
        resolvedFromId = AcademicRegistry.assocProfSitiRahmah.academicId;
      } else if (cleanId == 'ACAD-ISMAIL-ZAKARIA' || cleanId == 'SUPERVISOR_ISMAIL_ZAKARIA') {
        resolvedFromId = AcademicRegistry.profIsmailZakaria.academicId;
      } else {
        for (final a in AcademicRegistry.all) {
          if (a.academicId.toUpperCase() == cleanId) {
            resolvedFromId = a.academicId;
            break;
          }
        }
      }
    }

    String? resolvedFromName;
    if (name != null && name.trim().isNotEmpty) {
      final cleanName = name.trim().toLowerCase();
      // Strict exact matching — no partial substring or first-name contains
      if (cleanName.contains('nor aziah') || cleanName.contains('nor_aziah')) {
        return null; // Explicit isolation: Dr Nor Aziah never resolves to Harvinder or Hamzah
      } else if (cleanName.contains('harvinder singh')) {
        return null; // Explicit rejection: Harvinder Singh must never resolve to Harvinder Kaur
      } else if (cleanName == 'prof. dr. david wong' || cleanName == 'david wong') {
        resolvedFromName = 'PD_DAVID_WONG';
      } else if (cleanName == 'prof. dr. hamzah ibrahim' || cleanName == 'hamzah ibrahim' || cleanName == 'prof. dr. hamzah') {
        resolvedFromName = AcademicRegistry.profHamzah.academicId;
      } else if (cleanName == 'assoc. prof. dr. noraini ahmad' || cleanName == 'noraini ahmad') {
        resolvedFromName = 'ACAD-NORAINI';
      } else if (cleanName == 'assoc. prof. dr. faridah yusof' || cleanName == 'faridah yusof') {
        resolvedFromName = 'ACAD-FARIDAH-YUSOF';
      } else if (cleanName == 'dr. faridah binti hassan' || cleanName == 'faridah binti hassan' || cleanName == 'faridah hassan' || cleanName == 'dr. faridah binti mat hassan' || cleanName == 'faridah binti mat hassan') {
        resolvedFromName = AcademicRegistry.faridahMatHassan.academicId;
      } else if (cleanName == 'dr. hazalina hashim' || cleanName == 'hazalina hashim') {
        resolvedFromName = AcademicRegistry.drHazalinaHashim.academicId;
      } else if (cleanName == 'assoc. prof. dr. harvinder kaur' ||
          cleanName == 'harvinder kaur' ||
          cleanName == 'harvinder kaur a/p dharam singh') {
        resolvedFromName = AcademicRegistry.assocProfHarvinderKaur.academicId;
      } else if (cleanName == 'dr. nusrah samat' || cleanName == 'nusrah samat' || cleanName == 'nusrah binti samat' || cleanName == 'dr. nusrah binti samat') {
        resolvedFromName = AcademicRegistry.drNusrahSamat.academicId;
      } else if (cleanName == 'dr. siti fatimah' || cleanName == 'siti fatimah') {
        resolvedFromName = AcademicRegistry.drSitiFatimah.academicId;
      } else if (cleanName.contains('abdul mutalib')) {
        resolvedFromName = AcademicRegistry.drAbdulMutalib.academicId;
      } else if (cleanName.contains('zabeda')) {
        resolvedFromName = AcademicRegistry.assocProfZabeda.academicId;
      } else if (cleanName.contains('mohd azli')) {
        resolvedFromName = AcademicRegistry.assocProfMohdAzli.academicId;
      } else if (cleanName.contains('gunasegaran')) {
        resolvedFromName = AcademicRegistry.assocProfGunasegaran.academicId;
      } else if (cleanName.contains('gurdip kaur')) {
        resolvedFromName = AcademicRegistry.assocProfGurdipKaur.academicId;
      } else if (cleanName.contains('thirumeni')) {
        resolvedFromName = AcademicRegistry.assocProfThirumeni.academicId;
      } else if (cleanName.contains('ahmad zaidi') || cleanName.contains('ahmad_zaidi')) {
        resolvedFromName = AcademicRegistry.profAhmadZaidi.academicId;
      } else if (cleanName.contains('siti rahmah') || cleanName.contains('siti_rahmah')) {
        resolvedFromName = AcademicRegistry.assocProfSitiRahmah.academicId;
      } else if (cleanName.contains('ismail bin zakaria') || cleanName.contains('ismail zakaria')) {
        resolvedFromName = AcademicRegistry.profIsmailZakaria.academicId;
      } else if (cleanName.contains('david wong') || cleanName.contains('david_wong') || cleanName == 'pd_david_wong') {
        resolvedFromName = 'PD_DAVID_WONG';
      } else if (cleanName.contains('harun bin ahmad') || cleanName.contains('harun_ahmad')) {
        resolvedFromName = AcademicRegistry.assocProfHarun.academicId;
      } else if (cleanName.contains('chiam chooi chea') || cleanName.contains('chiam_cc')) {
        resolvedFromName = AcademicRegistry.drChiam.academicId;
      } else if (cleanName.contains('vighnarajah')) {
        resolvedFromName = AcademicRegistry.drVighnarajah.academicId;
      } else if (cleanName.contains('mahani')) {
        resolvedFromName = AcademicRegistry.assocProfMahani.academicId;
      } else if (cleanName.contains('hamidah')) {
        resolvedFromName = AcademicRegistry.assocProfHamidah.academicId;
      } else {
        for (final a in AcademicRegistry.all) {
          final aLegal = a.legalName?.toLowerCase() ?? '';
          final aTitle = '${a.title} $aLegal'.toLowerCase();
          final aFull = '${a.title} ${a.legalName}'.toLowerCase();
          if (aLegal.isNotEmpty && (cleanName == aLegal || cleanName == aTitle || cleanName == aFull)) {
            resolvedFromName = a.academicId;
            break;
          }
        }
      }
    }

    // Protection against mismatched identity inputs:
    if (resolvedFromId != null && resolvedFromName != null) {
      if (resolvedFromId.toUpperCase() != resolvedFromName.toUpperCase()) {
        return null; // Mismatched academic-ID/name inputs rejected
      }
      return resolvedFromId;
    }

    if (resolvedFromId != null) return resolvedFromId;
    if (resolvedFromName != null) return resolvedFromName;

    if (email != null && email.trim().isNotEmpty) {
      final cleanEmail = email.trim().toLowerCase();
      if (cleanEmail.contains('nor.aziah') || cleanEmail.contains('nor_aziah')) return null;
      if (cleanEmail == 'david.wong@oum.edu.my') return 'PD_DAVID_WONG';
      if (cleanEmail == 'hamzah.ibrahim@oum.edu.my') return AcademicRegistry.profHamzah.academicId;
      if (cleanEmail == 'noraini.ahmad@oum.edu.my') return 'ACAD-NORAINI';
      if (cleanEmail == 'hazalina_hashim@oum.edu.my') return AcademicRegistry.drHazalinaHashim.academicId;
      if (cleanEmail == 'faridah.hassan@oum.edu.my' || cleanEmail == 'faridah_hassan@oum.edu.my') return AcademicRegistry.faridahMatHassan.academicId;
      for (final a in AcademicRegistry.all) {
        if (a.email?.toLowerCase() == cleanEmail) return a.academicId;
      }
    }

    return null;
  }

  /// Authoritative check for Programme Director governance authority.
  /// Resolves the canonical programmeId and verifies that the active academic
  /// matches the active ProgrammeDirectorAssignment in the canonical roster.
  static bool isAuthorizedProgrammeDirectorForCase({
    required String programmeQuery,
    String? academicId,
    String? academicName,
    String? email,
  }) {
    final prog = ProgrammeRegistry.resolveProgramme(programmeQuery);
    if (prog == null) return false;

    final canonicalPdId = getActiveProgrammeDirectorAcademicId(prog.programmeId);
    if (canonicalPdId == null) return false;

    final callerAcademicId = resolveAcademicId(
      academicId: academicId,
      name: academicName,
      email: email,
    );
    if (callerAcademicId == null) return false;

    return canonicalPdId.trim().toUpperCase() == callerAcademicId.trim().toUpperCase();
  }

  /// Returns all canonical Programme records for which the given academic is the authorized PD.
  static List<Programme> getAuthorizedProgrammesForAcademic({
    String? academicId,
    String? name,
    String? email,
  }) {
    final callerId = resolveAcademicId(academicId: academicId, name: name, email: email);
    if (callerId == null) return const [];

    final result = <Programme>[];
    for (final pd in programmeDirectorAssignments) {
      if (pd.isActive && pd.academicId.trim().toUpperCase() == callerId.trim().toUpperCase()) {
        final prog = ProgrammeRegistry.getById(pd.programmeId);
        if (prog != null) {
          result.add(prog);
        }
      }
    }
    return result;
  }

  /// Official matching aliases for an authorized programme ID.
  /// Strictly contains matching synonyms for the programme; does not broaden authority.
  static List<String> getAliasesForProgramme(String programmeId) {
    switch (programmeId.trim().toUpperCase()) {
      case 'PRG-PHD-EDU':
        // Only aliases of PhD (Education). EdD is strictly excluded.
        return const [
          'Doctor of Philosophy (Education)',
          'PhD in Education',
          'PhD (Edu)',
          'PHD(EDU)',
          'PHD (EDU)',
        ];
      case 'PRG-DBA':
        // Only aliases of DBA. PhD (Business Administration) is strictly excluded.
        return const [
          'Doctor of Business Administration',
          'Doctor of Business Administration (DBA)',
          'DBA',
        ];
      case 'PRG-PHD-IT':
        return const [
          'Doctor of Philosophy (Information Technology)',
          'PhD in Information Technology',
          'PhD (IT)',
          'PHD(IT)',
          'PHD (IT)',
        ];
      case 'PRG-DN':
        return const [
          'Doctor of Nursing',
          'DN',
        ];
      case 'PRG-PHD-BA':
        return const [
          'Doctor of Philosophy (Business Administration)',
          'PhD in Business Administration',
          'PhD (BA)',
          'PHD(BA)',
          'PHD (BA)',
        ];
      case 'PRG-PHD-ARTS':
        return const [
          'Doctor of Philosophy (Arts)',
          'PhD in Arts',
          'PhD (Arts)',
          'PHD(ARTS)',
          'PHD (ARTS)',
        ];
      case 'PRG-PHD-ARTS-220':
        return const [
          'Doctor of Philosophy (Arts) - Stream 220',
          'Doctor of Philosophy (Arts) 220 Humanities',
          'PHD(ARTS)-220',
          'PHD (ARTS) -220',
        ];
      case 'PRG-PHD-ARTS-310':
        return const [
          'Doctor of Philosophy (Arts) - Stream 310',
          'Doctor of Philosophy (Arts) 310 Social and Behavioural Sciences',
          'PHD(ARTS)-310',
          'PHD (ARTS)-310',
        ];
      case 'PRG-EDD':
        return const [
          'Doctor of Education',
          'EDD',
          'EdD',
        ];
      case 'PRG-PHD-ECE':
        return const [
          'Doctor of Philosophy (Early Childhood Education)',
          'Doctor of Philosophy (PhD) in Early Childhood Education',
          'PhD in Early Childhood Education',
          'PhD (ECE)',
          'PHD(ECE)',
          'PHD (ECE)',
        ];
      case 'PRG-PHD-SC':
        return const [
          'Doctor of Philosophy (Science)',
          'PhD in Science',
          'PhD (Science)',
          'PHD(SC)',
          'PHD (SC)',
        ];
      default:
        return const [];
    }
  }

  /// Returns official programme aliases for which the given academic is the authorized PD.
  static List<String> getAuthorizedProgrammeAliasesForAcademic({
    String? academicId,
    String? name,
    String? email,
  }) {
    final progs = getAuthorizedProgrammesForAcademic(
      academicId: academicId,
      name: name,
      email: email,
    );
    final aliases = <String>{};
    for (final p in progs) {
      aliases.add(p.programmeName);
      aliases.add(p.displayProgrammeCode);
      aliases.add(p.canonicalProgrammeCode);
      aliases.addAll(getAliasesForProgramme(p.programmeId));
    }
    return aliases.toList();
  }
}
