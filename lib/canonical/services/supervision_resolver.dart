import '../models/supervision_models.dart';
import '../models/academic_models.dart';
import '../registries/academic_registry.dart';
import '../registries/organisational_assignment_resolver.dart';

/// Canonical Supervision Resolver for ORBIT.
///
/// Resolves Supervisor → Candidate relationships using canonical
/// SupervisionAppointment records.
///
/// INVARIANTS ENFORCED:
/// - Doctoral-only V1 scope (programmeLevelCode == 6).
/// - Grace Wong Ling (MN, Level 5, FAC-FTAS) is EXCLUDED from
///   Prof. Hamzah's Doctoral Supervisor Workspace.
/// - Supervisor capacity uses canonical rank maxima:
///     Professor = 50, Associate Professor = 45,
///     Senior Lecturer = 40, Lecturer = 20.
///
/// Reference: ORBIT_SYSTEM_ARCHITECTURE.md §5.3, §11.3
class SupervisionResolver {
  const SupervisionResolver._();

  // ===========================================================================
  // CANONICAL SUPERVISION APPOINTMENT REGISTRY
  //
  // Source of truth for all Supervisor ↔ Candidate relationships.
  // In Phase 3 this will be loaded from the canonical Candidate migration.
  // In Phase 2B it is seeded from the authoritative Prof. Hamzah roster
  // as confirmed by the Product Owner.
  // ===========================================================================

  /// Prof. Hamzah's 4 active doctoral supervisees.
  /// Authoritative roster from Product Owner audit.
  static final List<SupervisionAppointment> _canonicalAppointments = [
    // Ahmad Razak bin Ismail — PhD Education
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-AHMAD-RAZAK',
      candidateId: 'CAND-AHMAD-RAZAK',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2022, 1, 1),
    ),
    // Chong Mei Ling — PhD Education
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-CHONG-MEI',
      candidateId: 'CAND-CHONG-MEI-LING',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2022, 7, 1),
    ),
    // Kavitha A/P Rajan — PhD Business Administration / Education
    // Main Supervisor: Prof. Dr. Ahmad Zaidi (ACAD-AHMAD-ZAIDI)
    SupervisionAppointment(
      appointmentId: 'SVN-AHMAD-ZAIDI-KAVITHA',
      candidateId: 'CAND-KAVITHA-RAJAN',
      academicId: AcademicRegistry.profAhmadZaidi.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    // David Tan Wei Lun — DBA (PRG-DBA, Level 6, FAC-FBM)
    // Main Supervisor: Prof. Dr. Ahmad Zaidi (ACAD-AHMAD-ZAIDI)
    SupervisionAppointment(
      appointmentId: 'SVN-AHMAD-ZAIDI-DAVID-TAN',
      candidateId: 'CGS-2021-3904',
      academicId: AcademicRegistry.profAhmadZaidi.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Siti Hajar binti Osman — PhD Education
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-SITI-HAJAR',
      candidateId: 'CAND-SITI-HAJAR-OSMAN',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 7, 1),
    ),
    // Grace Wong Ling — Master of Nursing (MN), Level 5, FAC-FTAS
    // Supervisor: Assoc. Prof. Dr. Faridah Yusof (NOT Prof. Hamzah, NOT Dr. Faridah Hassan)
    // EXCLUDED from Prof. Hamzah's doctoral workspace.
    SupervisionAppointment(
      appointmentId: 'SVN-FARIDAH-GRACE-WONG',
      candidateId: 'CAND-GRACE-WONG-LING',
      academicId: 'ACAD-FARIDAH-YUSOF', // Assoc. Prof. Dr. Faridah Yusof (external)
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    // Ahmad Razak bin Ismail — Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad
    SupervisionAppointment(
      appointmentId: 'SVN-NORAINI-AHMAD-RAZAK',
      candidateId: 'CAND-AHMAD-RAZAK',
      academicId: 'ACAD-NORAINI',
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 6, 1),
    ),
    // Siti Hajar binti Osman — Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad
    SupervisionAppointment(
      appointmentId: 'SVN-NORAINI-SITI-HAJAR',
      candidateId: 'CAND-SITI-HAJAR-OSMAN',
      academicId: 'ACAD-NORAINI',
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 7, 1),
    ),
    // Sazrin bin Mohd — DBA (PRG-DBA, Level 6, FAC-FBM)
    // Main Supervisor: Prof. Dr. Ahmad Zaidi (ACAD-AHMAD-ZAIDI)
    SupervisionAppointment(
      appointmentId: 'SVN-AHMAD-ZAIDI-SAZRIN',
      candidateId: 'CGS-2026-PROP',
      academicId: AcademicRegistry.profAhmadZaidi.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2026, 1, 1),
    ),
    // Tan Siew Ling — PhD IT (Level 6, FAC-FTAS)
    // Main Supervisor: Prof. Dr. David Wong (PD_DAVID_WONG)
    SupervisionAppointment(
      appointmentId: 'SVN-DAVID-WONG-SIEW-LING',
      candidateId: 'CAND-8813',
      academicId: 'PD_DAVID_WONG',
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Harun bin Mat — PhD IT (Level 6, FAC-FTAS)
    // Main Supervisor: Prof. Dr. David Wong (PD_DAVID_WONG)
    SupervisionAppointment(
      appointmentId: 'SVN-DAVID-WONG-HARUN-MAT',
      candidateId: 'CAND-8822',
      academicId: 'PD_DAVID_WONG',
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2025, 1, 1),
    ),
    // Mohd Hafiz bin Yusof — PhD IT (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-DAVID-WONG-HAFIZ-YUSOF',
      candidateId: 'CAND-8839',
      academicId: 'PD_DAVID_WONG',
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 9, 1),
    ),
    // Devi a/p Murugan — PhD IT (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-DAVID-WONG-DEVI-MURUGAN',
      candidateId: 'CAND-8833',
      academicId: 'PD_DAVID_WONG',
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Siti Sarah binti Wan — PhD BA (Level 6)
    // Initial Main Supervisor prior to PGR02 handover: Prof. Dr. Ismail bin Zakaria
    SupervisionAppointment(
      appointmentId: 'SVN-ISMAIL-ZAKARIA-SITI-SARAH',
      candidateId: 'CAND-8823',
      academicId: AcademicRegistry.profIsmailZakaria.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Ahmad Faizal bin Rashid — DBA (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-AHMAD-ZAIDI-FAIZAL',
      candidateId: 'CAND-8834',
      academicId: AcademicRegistry.profAhmadZaidi.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 5, 1),
    ),
    // Edwin Soo Kim Seng — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-EDWIN-SOO',
      candidateId: 'CGS00549611',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    // Priya Subramaniam — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-PRIYA',
      candidateId: 'CGS-2022-4412',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2022, 9, 1),
    ),
    // Zulfaqar bin Osman — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HAMZAH-ZULFAQAR',
      candidateId: 'CAND-8830',
      academicId: AcademicRegistry.profHamzah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Tan Wei Ming — EdD (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-MAHANI-TAN-WEI-MING',
      candidateId: 'CAND-8802',
      academicId: AcademicRegistry.assocProfMahani.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 9, 1),
    ),
    // Fatimah binti Hassan — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-MAHANI-FATIMAH',
      candidateId: 'CAND-8831',
      academicId: AcademicRegistry.assocProfMahani.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 5, 1),
    ),
    // CHAN KONG LOONG — DBA (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-MUTALIB-CHAN-KONG-LOONG',
      candidateId: 'CGS04687429',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2025, 5, 1),
    ),
    // Ramesh A/L Surianarayanan — DBA (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-MUTALIB-RAMESH',
      candidateId: 'CGS02193629',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    // Lim Chee Seng — DBA (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-MUTALIB-LIM-CHEE-SENG',
      candidateId: 'CAND-8832',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2021, 9, 1),
    ),
    // CHEW YEE KING — DBA (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-CHIAM-CHEW-YEE-KING',
      candidateId: 'CGS03471529',
      academicId: AcademicRegistry.drChiam.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Mohd Faiz Bin Shahril — PhD IT (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-CHIAM-MOHD-FAIZ',
      candidateId: 'CGS-2024-0021',
      academicId: AcademicRegistry.drChiam.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    // Syed Farhan bin Syed Ali — PhD Science (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HARUN-SYED-FARHAN',
      candidateId: 'CAND-8812',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 9, 1),
    ),
    // Mariam binti Abdul Rahman — DN (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HARUN-MARIAM',
      candidateId: 'CGS-2024-5519',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 5, 1),
    ),
    // Nurul Ain binti Hassan — PhD IT (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HARUN-NURUL-AIN',
      candidateId: 'CAND-8837',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 5, 1),
    ),
    // Norhaslinda binti Ramli — PhD Arts (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HAMIDAH-NORHASLINDA',
      candidateId: 'CAND-8850',
      academicId: AcademicRegistry.assocProfHamidah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 9, 1),
    ),
    // Azman bin Hashim — PhD Arts (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-HAMIDAH-AZMAN',
      candidateId: 'CGS-2019-1104',
      academicId: AcademicRegistry.assocProfHamidah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2019, 5, 1),
    ),
    // Zainab binti Abu Bakar — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-VIGHNA-ZAINAB',
      candidateId: 'CAND-8815',
      academicId: AcademicRegistry.drVighnarajah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    // Nurul Huda Binti Razali — PhD Education (Level 6)
    SupervisionAppointment(
      appointmentId: 'SVN-VIGHNA-NURUL-HUDA',
      candidateId: 'CGS-2019-9012',
      academicId: AcademicRegistry.drVighnarajah.academicId,
      role: SupervisionRole.mainSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2019, 9, 1),
    ),
    // =========================================================================
    // CANONICAL CO-SUPERVISOR APPOINTMENTS (SINGLE SOURCE OF TRUTH)
    // =========================================================================
    // Dr. Abdul Mutalib — Co-Supervisor for Kavitha a/p Rajan & Ahmad Faizal bin Rashid
    SupervisionAppointment(
      appointmentId: 'SVN-CO-MUTALIB-KAVITHA',
      candidateId: 'CAND-KAVITHA-RAJAN',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 9, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-MUTALIB-FAIZAL',
      candidateId: 'CAND-8834',
      academicId: AcademicRegistry.drAbdulMutalib.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 5, 1),
    ),
    // Assoc. Prof. Dr. Zabeda Abdul Hamid — Co-Supervisor for Sazrin, David Tan, Siti Sarah, Chan Kong Loong, Ramesh, Lim Chee Seng
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-SAZRIN',
      candidateId: 'CGS-2026-PROP',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2026, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-DAVID-TAN',
      candidateId: 'CGS-2021-3904',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-SITI-SARAH',
      candidateId: 'CAND-8823',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-CHAN-KONG-LOONG',
      candidateId: 'CGS04687429',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2025, 5, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-RAMESH',
      candidateId: 'CGS02193629',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-ZABEDA-LIM-CHEE-SENG',
      candidateId: 'CAND-8832',
      academicId: AcademicRegistry.assocProfZabeda.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2021, 9, 1),
    ),
    // Assoc. Prof. Dr. Mahani binti Abdul Malik — Co-Supervisor for Zainab & Nurul Huda
    SupervisionAppointment(
      appointmentId: 'SVN-CO-MAHANI-ZAINAB',
      candidateId: 'CAND-8815',
      academicId: AcademicRegistry.assocProfMahani.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-MAHANI-NURUL-HUDA',
      candidateId: 'CGS-2019-9012',
      academicId: AcademicRegistry.assocProfMahani.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2019, 9, 1),
    ),
    // Assoc. Prof. Dr. Harun bin Ahmad — Co-Supervisor for Harun bin Mat, Mohd Hafiz, Chew Yee King, Mohd Faiz
    SupervisionAppointment(
      appointmentId: 'SVN-CO-HARUN-HARUN-MAT',
      candidateId: 'CAND-8822',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2025, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-HARUN-HAFIZ-YUSOF',
      candidateId: 'CAND-8839',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2023, 9, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-HARUN-CHEW-YEE-KING',
      candidateId: 'CGS03471529',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
    SupervisionAppointment(
      appointmentId: 'SVN-CO-HARUN-MOHD-FAIZ',
      candidateId: 'CGS-2024-0021',
      academicId: AcademicRegistry.assocProfHarun.academicId,
      role: SupervisionRole.coSupervisor,
      appointmentStatus: AppointmentStatus.accepted,
      effectiveFrom: DateTime(2024, 1, 1),
    ),
  ];

  // ===========================================================================
  // CANDIDATE LEVEL REGISTRY
  //
  // Maps candidateId -> programmeLevelCode for V1 doctoral scope enforcement.
  // In Phase 3 this derives from Candidate.programmeId -> ProgrammeRegistry.
  // ===========================================================================

  static const Map<String, int> _candidateLevelMap = {
    'CAND-AHMAD-RAZAK': 6,       // PhD Education — DOCTORAL
    'CAND-CHONG-MEI-LING': 6,    // PhD Education — DOCTORAL
    'CAND-KAVITHA-RAJAN': 6,     // PhD / DBA — DOCTORAL
    'CGS-2022-9011': 6,          // PhD / DBA — DOCTORAL
    'CAND-8809': 6,              // PhD / DBA — DOCTORAL
    'CGS-2021-3904': 6,          // DBA — DOCTORAL
    'CAND-8806': 6,              // DBA — DOCTORAL
    'CAND-SITI-HAJAR-OSMAN': 6,  // PhD Education — DOCTORAL
    'CAND-GRACE-WONG-LING': 5,   // Master of Nursing (MN) — MASTER (Level 5)
    'CGS-2026-PROP': 6,          // DBA — DOCTORAL
    'CAND-SAZRIN-MOHD': 6,       // DBA — DOCTORAL
    'CAND-8813': 6,              // PhD IT — DOCTORAL
    'CAND-8822': 6,              // PhD IT — DOCTORAL
    'CAND-8839': 6,              // PhD IT — DOCTORAL
    'CAND-8833': 6,              // PhD IT — DOCTORAL
    'CAND-8823': 6,              // PhD BA — DOCTORAL
    'CAND-8834': 6,              // DBA — DOCTORAL
    'CGS00549611': 6,            // PhD Education — DOCTORAL
    'CGS-2022-4412': 6,          // PhD Education — DOCTORAL
    'CAND-8830': 6,              // PhD Education — DOCTORAL
    'CAND-8802': 6,              // EdD — DOCTORAL
    'CAND-8831': 6,              // PhD Education — DOCTORAL
    'CGS04687429': 6,            // DBA — DOCTORAL
    'CGS02193629': 6,            // DBA — DOCTORAL
    'CAND-8832': 6,              // DBA — DOCTORAL
    'CGS03471529': 6,            // DBA — DOCTORAL
    'CGS-2024-0021': 6,          // PhD IT — DOCTORAL
    'CAND-8812': 6,              // PhD Science — DOCTORAL
    'CGS-2024-5519': 6,          // DN — DOCTORAL
    'CAND-8837': 6,              // PhD IT — DOCTORAL
    'CAND-8850': 6,              // PhD Arts — DOCTORAL
    'CGS-2019-1104': 6,          // PhD Arts — DOCTORAL
    'CAND-8815': 6,              // PhD Education — DOCTORAL
    'CGS-2019-9012': 6,          // PhD Education — DOCTORAL
    'CAND-8841': 6,              // PhD Education — DOCTORAL
    'CAND-8842': 6,              // DBA — DOCTORAL
  };

  /// Dynamic supervision handover state (populated when a supervisor accepts
  /// a post-MJPAU PGR01/PGR02 appointment offer in ORBIT).
  static final Set<String> _dynamicDoctoralCandidateIds = <String>{};
  static final Map<String, SupervisionAppointment> _dynamicTerminatedByAppointmentId =
      <String, SupervisionAppointment>{};
  static final List<SupervisionAppointment> _dynamicAcceptedAppointments =
      <SupervisionAppointment>[];

  /// Applies an accepted PGR01/PGR02 supervision handover to the canonical registry:
  /// - Archives/terminates prior active appointments of the same role for [candidateId]
  ///   (preserving them as historical/archived records for outgoing supervisor credentials & claims).
  /// - Activates the new [SupervisionAppointment] for [newSupervisorAcademicId].
  static void applyAcceptedSupervisionHandover({
    required String candidateId,
    required String newSupervisorAcademicId,
    String? previousSupervisorAcademicId,
    SupervisionRole role = SupervisionRole.mainSupervisor,
    DateTime? effectiveAt,
  }) {
    final now = effectiveAt ?? DateTime.now();
    final newCanonicalId = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: newSupervisorAcademicId,
          name: newSupervisorAcademicId,
        ) ??
        newSupervisorAcademicId.trim();
    final prevCanonicalId = previousSupervisorAcademicId != null &&
            previousSupervisorAcademicId.trim().isNotEmpty
        ? (OrganisationalAssignmentResolver.resolveAcademicId(
              academicId: previousSupervisorAcademicId,
              name: previousSupervisorAcademicId,
            ) ??
            previousSupervisorAcademicId.trim())
        : null;

    _dynamicDoctoralCandidateIds.add(candidateId);

    // Mark any prior active canonical or dynamic appointment of the replaced role (or explicit previous supervisor) as terminated/archived
    for (final existing in [
      ..._canonicalAppointments,
      ..._dynamicAcceptedAppointments,
    ]) {
      final matchesCandidate = existing.candidateId == candidateId;
      final matchesRoleOrPrev = existing.role == role ||
          (prevCanonicalId != null &&
              existing.academicId.toUpperCase() == prevCanonicalId.toUpperCase());
      final isNotIncoming =
          existing.academicId.toUpperCase() != newCanonicalId.toUpperCase();
      if (matchesCandidate && matchesRoleOrPrev && isNotIncoming) {
        _dynamicTerminatedByAppointmentId[existing.appointmentId] =
            SupervisionAppointment(
          appointmentId: existing.appointmentId,
          candidateId: existing.candidateId,
          academicId: existing.academicId,
          role: existing.role,
          appointmentStatus: AppointmentStatus.terminated,
          effectiveFrom: existing.effectiveFrom,
          effectiveTo: now,
          approvedAt: existing.approvedAt,
          acceptedAt: existing.acceptedAt,
        );
      }
    }

    _dynamicAcceptedAppointments.removeWhere(
      (a) =>
          a.candidateId == candidateId &&
          a.academicId.toUpperCase() == newCanonicalId.toUpperCase() &&
          a.role == role,
    );

    _dynamicAcceptedAppointments.add(
      SupervisionAppointment(
        appointmentId: 'SVN-DYN-$candidateId-${newCanonicalId.toUpperCase()}',
        candidateId: candidateId,
        academicId: newCanonicalId,
        role: role,
        appointmentStatus: AppointmentStatus.accepted,
        effectiveFrom: now,
        approvedAt: now,
        acceptedAt: now,
      ),
    );
  }

  /// Returns archived/terminated appointments for a supervisor (used for personal credential & claim records).
  static List<SupervisionAppointment> getArchivedAppointmentsForSupervisor(
    String supervisorAcademicId,
  ) {
    final clean = supervisorAcademicId.trim();
    final canonicalId = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: clean,
          name: clean,
        ) ??
        clean;
    return _effectiveAppointments
        .where(
          (a) =>
              a.academicId.toUpperCase() == canonicalId.toUpperCase() &&
              a.appointmentStatus == AppointmentStatus.terminated,
        )
        .toList();
  }

  /// Resets dynamic supervision handovers (for automated unit/widget tests).
  static void resetDynamicHandoversForTesting() {
    _dynamicDoctoralCandidateIds.clear();
    _dynamicTerminatedByAppointmentId.clear();
    _dynamicAcceptedAppointments.clear();
  }

  static List<SupervisionAppointment> get _effectiveAppointments {
    final merged = <SupervisionAppointment>[];
    for (final base in _canonicalAppointments) {
      merged.add(_dynamicTerminatedByAppointmentId[base.appointmentId] ?? base);
    }
    for (final dyn in _dynamicAcceptedAppointments) {
      merged.add(_dynamicTerminatedByAppointmentId[dyn.appointmentId] ?? dyn);
    }
    return merged;
  }

  // ===========================================================================
  // RESOLUTION METHODS
  // ===========================================================================

  /// Returns all active SupervisionAppointments where the given academic
  /// is the supervisor (any role).
  ///
  /// Enforces exact canonical academic identity resolution without permissive
  /// first-name substring checks.
  static List<SupervisionAppointment> getAllActiveAppointmentsForSupervisor(
    String supervisorAcademicId,
  ) {
    final clean = supervisorAcademicId.trim();
    final canonicalId = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: clean,
          name: clean,
        ) ??
        clean;

    return _effectiveAppointments
        .where(
          (a) =>
              a.academicId.toUpperCase() == canonicalId.toUpperCase() &&
              a.appointmentStatus != AppointmentStatus.terminated &&
              a.appointmentStatus != AppointmentStatus.declined,
        )
        .toList();
  }

  /// Returns true if the academic is recognized and covered by the authoritative
  /// canonical supervision source.
  ///
  /// For covered academics, an empty appointment list definitively represents
  /// zero active supervisees (not an unmigrated source).
  static bool isCoveredByCanonicalSource(String academicIdOrName) {
    final clean = academicIdOrName.trim().toUpperCase();
    if (AcademicRegistry.getById(clean) != null) return true;
    final canonicalId = OrganisationalAssignmentResolver.resolveAcademicId(
      academicId: academicIdOrName,
      name: academicIdOrName,
    );
    if (canonicalId == null) return false;
    final idUpper = canonicalId.toUpperCase();
    return idUpper == 'PD_DAVID_WONG' ||
        idUpper == AcademicRegistry.profHamzah.academicId.toUpperCase() ||
        idUpper == 'ACAD-NORAINI' ||
        idUpper == 'ACAD-FARIDAH-YUSOF' ||
        AcademicRegistry.getById(idUpper) != null;
  }

  /// Returns active doctoral-only SupervisionAppointments for a supervisor.
  ///
  /// DOCTORAL SCOPE (V1): programmeLevelCode == 6 ONLY.
  /// Master-level candidates (Level 5) such as Grace Wong Ling are
  /// strictly excluded from this result.
  static List<SupervisionAppointment> getActiveDoctorialSupervisees(
    String supervisorAcademicId,
  ) {
    return getAllActiveAppointmentsForSupervisor(supervisorAcademicId)
        .where((a) => _isDoctoralCandidate(a.candidateId))
        .toList();
  }

  /// Returns true if the candidate is enrolled in a doctoral programme (Level 6).
  static bool _isDoctoralCandidate(String candidateId) {
    return _dynamicDoctoralCandidateIds.contains(candidateId) ||
        (_candidateLevelMap[candidateId] ?? 0) == 6;
  }

  /// Returns true if a candidate is an active supervisee of the given supervisor.
  ///
  /// Enforces doctoral scope — non-doctoral candidates always return false
  /// regardless of actual appointment record.
  static bool isSuperviseeOf(
    String supervisorAcademicId,
    String candidateId,
  ) {
    return getActiveDoctorialSupervisees(supervisorAcademicId)
        .any((a) => a.candidateId == candidateId);
  }

  /// Resolves the main supervisor academicId for a candidate.
  ///
  /// Returns null if no active main supervisor appointment exists.
  static String? resolveMainSupervisorId(String candidateId) {
    for (final a in _effectiveAppointments) {
      if (a.candidateId == candidateId &&
          a.role == SupervisionRole.mainSupervisor &&
          a.appointmentStatus != AppointmentStatus.terminated &&
          a.appointmentStatus != AppointmentStatus.declined) {
        return a.academicId;
      }
    }
    return null;
  }

  /// Returns the canonical supervision capacity result for a supervisor.
  ///
  /// Uses rank-based capacity maxima:
  ///   Professor        = 50
  ///   Associate Professor = 45
  ///   Senior Lecturer  = 40
  ///   Lecturer         = 20
  ///
  /// Active count = number of active DOCTORAL supervisees.
  static SupervisionCapacityResult getSupervisorCapacity(
    String supervisorAcademicId,
  ) {
    final clean = supervisorAcademicId.trim();
    final canonicalId = OrganisationalAssignmentResolver.resolveAcademicId(
          academicId: clean,
          name: clean,
        ) ??
        clean;

    final academic = AcademicRegistry.getById(canonicalId);
    AcademicRank? authoritativeRank = academic?.academicRank;
    if (authoritativeRank == null) {
      if (canonicalId.toUpperCase() == 'ACAD-NORAINI' || clean.toLowerCase().contains('noraini')) {
        authoritativeRank = AcademicRank.associateProfessor;
      } else if (canonicalId.toUpperCase() == 'PD_DAVID_WONG' ||
          clean.toLowerCase().contains('david wong') ||
          canonicalId.toUpperCase() == AcademicRegistry.profHamzah.academicId.toUpperCase()) {
        authoritativeRank = AcademicRank.professor;
      }
    }
    final int maxCapacity = _rankCapacity(authoritativeRank);
    final int activeCount =
        getActiveDoctorialSupervisees(canonicalId).length;
    return SupervisionCapacityResult(
      supervisorAcademicId: canonicalId,
      maxCapacity: maxCapacity,
      activeDoctoralCount: activeCount,
      availableSlots: maxCapacity - activeCount,
    );
  }

  /// Resolves canonical rank-based maximum supervision capacity.
  static int _rankCapacity(AcademicRank? rank) {
    switch (rank) {
      case AcademicRank.professor:
        return 50;
      case AcademicRank.associateProfessor:
        return 45;
      case AcademicRank.seniorLecturer:
        return 40;
      case AcademicRank.lecturer:
        return 20;
      case null:
        return 20; // conservative default
    }
  }

  /// Returns all canonical appointments (for testing/audit).
  static List<SupervisionAppointment> get allAppointments =>
      List.unmodifiable(_canonicalAppointments);
}

/// Result of a supervision capacity query.
class SupervisionCapacityResult {
  const SupervisionCapacityResult({
    required this.supervisorAcademicId,
    required this.maxCapacity,
    required this.activeDoctoralCount,
    required this.availableSlots,
  });

  final String supervisorAcademicId;
  final int maxCapacity;
  final int activeDoctoralCount;
  final int availableSlots;

  @override
  String toString() =>
      'Capacity: $activeDoctoralCount / $maxCapacity ($availableSlots available)';
}
