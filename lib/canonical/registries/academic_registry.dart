import '../models/academic_models.dart';

/// Canonical Academic Registry for ORBIT.
///
/// Derived authoritatively from internal_academician_by_faculty.xlsx,
/// dean_by_faculty.xlsx, pgc_members_by_faculty.xlsx, and ORBIT_CANONICAL_REFERENCE.md.
///
/// Encapsulates the canonical Prof. Hamzah persona and institutional role holders.
class AcademicRegistry {
  const AcademicRegistry._();

  // ===========================================================================
  // CANONICAL PERSONAS
  // ===========================================================================

  /// Prof. Dr. Hamzah Ibrahim
  /// External Malaysian Academic | Professor | Primary Faculty: FAC-FoE
  /// Total Capacity: 50 | Active Doctoral Supervisees: 4 | Available: 46
  static const Academic profHamzah = Academic(
    academicId: 'ACAD-HAMZAH',
    title: 'Prof. Dr.',
    legalName: null,
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.external,
    academicCategory: AcademicCategory.externalMalaysian,
    paymentTreatment: PaymentTreatment.directHonorarium,
    employerInstitution: null,
    email: null,
    phone: null,
    profileStatus: 'ACTIVE',
  );

  /// Assoc. Prof. Dr. Zabeda Abdul Hamid
  /// External Malaysian Academic | Associate Professor | Primary Faculty: FAC-EXT-IIUM
  /// Appointed External Assessor for Sazrin bin Mohd (CGS-2026-PROP)
  static const Academic assocProfZabeda = Academic(
    academicId: 'ACAD-EXT-ZABEDA',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Zabeda Abdul Hamid',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.external,
    academicCategory: AcademicCategory.externalMalaysian,
    paymentTreatment: PaymentTreatment.directHonorarium,
    employerInstitution: 'International Islamic University Malaysia',
    email: 'zabeda@iium.edu.my',
    phone: '+60 3-6421 6421',
    profileStatus: 'ACTIVE',
  );

  // ===========================================================================
  // CANONICAL FACULTY DEANS (from dean_by_faculty.xlsx)
  // ===========================================================================

  static const Academic assocProfZahir = Academic(
    academicId: 'ACAD-ZAHIR-OSMAN',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Zahir bin Osman',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'zahir_osman@oum.edu.my',
    staffNumber: 'OUM00201',
  );

  static const Academic assocProfHamidah = Academic(
    academicId: 'ACAD-HAMIDAH-MAT',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Hamidah binti Mat',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'hamidah_mat@oum.edu.my',
    staffNumber: 'OUM00202',
  );

  static const Academic assocProfMahani = Academic(
    academicId: 'ACAD-MAHANI-MALIK',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Mahani binti Abdul Malik',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'mahani_malik@oum.edu.my',
    staffNumber: 'OUM00203',
  );

  static const Academic assocProfRaziana = Academic(
    academicId: 'ACAD-RAZIANA-AZIZ',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Raziana binti Che Aziz',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'raziana_aziz@oum.edu.my',
    staffNumber: 'OUM00204',
  );

  static const Academic profNanthaKumar = Academic(
    academicId: 'ACAD-NANTHA-KUMAR',
    title: 'Prof. Dr.',
    legalName: 'Nantha Kumar a/l Subramaniam',
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'nanthakumar@oum.edu.my',
    staffNumber: 'OUM00205',
  );

  // Backward-compatibility references
  static const Academic profAhmadZainuddin = assocProfZahir;
  static const Academic assocProfChePee = assocProfHamidah;
  static const Academic assocProfAzizan = assocProfMahani;
  static const Academic profAfzhanKhan = assocProfRaziana;
  static const Academic profSafiahAhmad = profNanthaKumar;

  // ===========================================================================
  // CANONICAL PROGRAMME DIRECTORS (from programme_director_by_programme.xlsx)
  // ===========================================================================

  static const Academic assocProfHarvinderKaur = Academic(
    academicId: 'ACAD-HARVINDER-KAUR',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Harvinder Kaur a/p Dharam Singh',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'harvinder_kaur@oum.edu.my',
    staffNumber: 'OUM00301',
  );

  static const Academic drNusrahSamat = Academic(
    academicId: 'ACAD-NUSRAH-SAMAT',
    title: 'Dr.',
    legalName: 'Nusrah binti Samat',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'nusrah_samat@oum.edu.my',
    staffNumber: 'OUM00302',
  );

  static const Academic drHazalinaHashim = Academic(
    academicId: 'ACAD-HAZALINA-HASHIM',
    title: 'Dr.',
    legalName: 'Hazalina binti Hashim',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'hazalina_hashim@oum.edu.my',
    staffNumber: 'OUM00303',
  );

  static const Academic drSitiFatimah = Academic(
    academicId: 'ACAD-SITI-FATIMAH',
    title: 'Dr.',
    legalName: 'Siti Fatimah binti Md. Shariff',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'sitifatimah_shariff@oum.edu.my',
    staffNumber: 'OUM00304',
  );

  static const Academic drAbdulMutalib = Academic(
    academicId: 'ACAD-ABDUL-MUTALIB',
    title: 'Dr.',
    legalName: 'Abdul Mutalib bin Mohamed Azim',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'abdul_mutalib@oum.edu.my',
    staffNumber: 'OUM00305',
  );

  static const Academic assocProfMohdAzli = Academic(
    academicId: 'ACAD-MOHD-AZLI',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Mohd Azli bin Jailani',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'mohdazli_jailani@oum.edu.my',
    staffNumber: 'OUM00306',
  );

  static const Academic assocProfGunasegaran = Academic(
    academicId: 'ACAD-GUNASEGARAN',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Gunasegaran a/l Karuppannan',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'gunasegaran@oum.edu.my',
    staffNumber: 'OUM00307',
  );

  static const Academic assocProfGurdipKaur = Academic(
    academicId: 'ACAD-GURDIP-KAUR',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Gurdip Kaur a/p Saminder Singh',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'gurdip_kaur@oum.edu.my',
    staffNumber: 'OUM00308',
  );

  static const Academic assocProfThirumeni = Academic(
    academicId: 'ACAD-THIRUMENI',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Thirumeni a/p T Subramaniam',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'thirumeni@oum.edu.my',
    staffNumber: 'OUM00309',
  );

  static const Academic profAhmadZaidi = Academic(
    academicId: 'ACAD-AHMAD-ZAIDI',
    title: 'Prof. Dr.',
    legalName: 'Ahmad Zaidi',
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'ahmad_zaidi@oum.edu.my',
    staffNumber: 'OUM00310',
  );

  static const Academic profDavidWong = Academic(
    academicId: 'PD_DAVID_WONG',
    title: 'Prof. Dr.',
    legalName: 'David Wong',
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'david.wong@oum.edu.my',
    staffNumber: 'OUM00311',
  );

  static const Academic assocProfHarun = Academic(
    academicId: 'ACAD-HARUN-AHMAD',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Harun bin Ahmad',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'harun_ahmad@oum.edu.my',
    staffNumber: 'OUM00312',
  );

  static const Academic drChiam = Academic(
    academicId: 'ACAD-CHIAM-CHOOI-CHEA',
    title: 'Dr.',
    legalName: 'Chiam Chooi Chea',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'chiam_cc@oum.edu.my',
    staffNumber: 'OUM00313',
  );

  static const Academic drVighnarajah = Academic(
    academicId: 'ACAD-VIGHNARAJAH',
    title: 'Dr.',
    legalName: 'S. Vighnarajah',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'vighnarajah@oum.edu.my',
    staffNumber: 'OUM00314',
  );

  // OUMGC Leadership / PGC Chair
  static const Academic profSanthiRaghavan = Academic(
    academicId: 'ACAD-SANTHI-RAGHAVAN',
    title: 'Prof. Dr.',
    legalName: 'Santhi Raghavan',
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'santhi_raghavan@oum.edu.my',
    staffNumber: 'OUM00001',
  );

  // Faculty Budget Coordinators
  static const Academic norazlinaAbdulAziz = Academic(
    academicId: 'ACAD-NORAZLINA',
    title: 'Mdm.',
    legalName: 'Norazlina binti Abdul Aziz',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'norazlina_aziz@oum.edu.my',
  );

  static const Academic sitiHajarMohdNor = Academic(
    academicId: 'ACAD-SITI-HAJAR',
    title: 'Dr.',
    legalName: 'Siti Hajar binti Mohd Nor',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'siti_hajar@oum.edu.my',
  );

  static const Academic faridahMatHassan = Academic(
    academicId: 'ACAD-FARIDAH',
    title: 'Dr.',
    legalName: 'Faridah binti Mat Hassan',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'faridah_hassan@oum.edu.my',
  );

  static const Academic zulhasniOthman = Academic(
    academicId: 'ACAD-ZULHASNI',
    title: 'Dr.',
    legalName: 'Zulhasni bin Othman',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'zulhasni@oum.edu.my',
  );

  static const Academic nurulAinMohamad = Academic(
    academicId: 'ACAD-NURUL-AIN',
    title: 'Dr.',
    legalName: 'Nurul Ain binti Mohamad',
    academicRank: AcademicRank.seniorLecturer,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'nurul_ain@oum.edu.my',
  );

  static const Academic assocProfNoraini = Academic(
    academicId: 'ACAD-NORAINI',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Noraini binti Ahmad',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'noraini.ahmad@oum.edu.my',
    staffNumber: 'OUM00105',
  );

  static const Academic assocProfSitiRahmah = Academic(
    academicId: 'ACAD-SITI-RAHMAH',
    title: 'Assoc. Prof. Dr.',
    legalName: 'Siti Rahmah',
    academicRank: AcademicRank.associateProfessor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'siti.rahmah@oum.edu.my',
    staffNumber: 'OUM00108',
  );

  static const Academic profIsmailZakaria = Academic(
    academicId: 'ACAD-ISMAIL-ZAKARIA',
    title: 'Prof. Dr.',
    legalName: 'Ismail bin Zakaria',
    academicRank: AcademicRank.professor,
    institutionalRelationship: InstitutionalRelationship.internal,
    academicCategory: AcademicCategory.regularFaculty,
    paymentTreatment: PaymentTreatment.salariedInternal,
    employerInstitution: 'Open University Malaysia',
    email: 'ismail.zakaria@oum.edu.my',
    staffNumber: 'OUM00109',
  );

  // ===========================================================================
  // FACULTY AFFILIATIONS
  // ===========================================================================

  static final List<AcademicFacultyAffiliation> affiliations = [
    // Prof. Hamzah -> Primary FAC-FoE
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-HAMZAH-FOE',
      academicId: profHamzah.academicId,
      facultyId: 'FAC-FoE',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2020, 1, 1),
      isActive: true,
    ),
    // Deans
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-AHMAD-FBM',
      academicId: profAhmadZainuddin.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-CHEPEE-FSSH',
      academicId: assocProfChePee.academicId,
      facultyId: 'FAC-FSSH',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-AZIZAN-FOE',
      academicId: assocProfAzizan.academicId,
      facultyId: 'FAC-FoE',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-AFZHAN-FTAS',
      academicId: profAfzhanKhan.academicId,
      facultyId: 'FAC-FTAS',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-SAFIAH-FCA',
      academicId: profSafiahAhmad.academicId,
      facultyId: 'FAC-FCA',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    // Programme Directors
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-HARVINDER-FOE',
      academicId: assocProfHarvinderKaur.academicId,
      facultyId: 'FAC-FoE',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-NUSRAH-FBM',
      academicId: drNusrahSamat.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-HAZALINA-FCA',
      academicId: drHazalinaHashim.academicId,
      facultyId: 'FAC-FCA',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-SITIFATIMAH-FTAS',
      academicId: drSitiFatimah.academicId,
      facultyId: 'FAC-FTAS',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-ABDULMUTALIB-FBM',
      academicId: drAbdulMutalib.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-MOHDAZLI-FSSH',
      academicId: assocProfMohdAzli.academicId,
      facultyId: 'FAC-FSSH',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-GUNASEGARAN-FOE',
      academicId: assocProfGunasegaran.academicId,
      facultyId: 'FAC-FoE',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-GURDIP-FOE',
      academicId: assocProfGurdipKaur.academicId,
      facultyId: 'FAC-FoE',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-THIRUMENI-FTAS',
      academicId: assocProfThirumeni.academicId,
      facultyId: 'FAC-FTAS',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-AHMADZAIDI-FBM',
      academicId: profAhmadZaidi.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-SITIRAHMAH-FBM',
      academicId: assocProfSitiRahmah.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2021, 1, 1),
      isActive: true,
    ),
    AcademicFacultyAffiliation(
      affiliationId: 'AFF-ISMAILZAKARIA-FBM',
      academicId: profIsmailZakaria.academicId,
      facultyId: 'FAC-FBM',
      affiliationType: AffiliationType.primary,
      effectiveFrom: DateTime(2020, 1, 1),
      isActive: true,
    ),
  ];

  static const List<Academic> all = [
    profHamzah,
    assocProfZahir,
    assocProfHamidah,
    assocProfMahani,
    assocProfRaziana,
    profNanthaKumar,
    assocProfHarvinderKaur,
    drNusrahSamat,
    drHazalinaHashim,
    drSitiFatimah,
    profSanthiRaghavan,
    norazlinaAbdulAziz,
    sitiHajarMohdNor,
    faridahMatHassan,
    zulhasniOthman,
    nurulAinMohamad,
    assocProfNoraini,
    assocProfSitiRahmah,
    profIsmailZakaria,
    drAbdulMutalib,
    assocProfMohdAzli,
    assocProfGunasegaran,
    assocProfGurdipKaur,
    assocProfThirumeni,
    profAhmadZaidi,
    profDavidWong,
    assocProfHarun,
    drChiam,
    drVighnarajah,
  ];

  static Academic? getById(String academicId) {
    final clean = academicId.trim().toUpperCase();
    for (final a in all) {
      if (a.academicId.toUpperCase() == clean) return a;
    }
    return null;
  }

  static String? getPrimaryFacultyId(String academicId) {
    final clean = academicId.trim().toUpperCase();
    for (final aff in affiliations) {
      if (aff.academicId.toUpperCase() == clean && aff.isPrimary && aff.isActive) {
        return aff.facultyId;
      }
    }
    return null;
  }
}
