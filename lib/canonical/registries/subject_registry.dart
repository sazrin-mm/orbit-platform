import '../models/subject_models.dart';

/// Canonical Research & Project Subject Registry for ORBIT.
///
/// Derived authoritatively from research_subject_by_program.xlsx.
class SubjectRegistry {
  const SubjectRegistry._();

  // ===========================================================================
  // CANONICAL SUBJECT ENTITIES
  // ===========================================================================

  // Doctoral Subjects
  static const Subject bpdd7201 = Subject(
    subjectCode: 'BPDD7201',
    subjectName: 'Doctoral Research - 1 (Proposal)',
    subjectType: SubjectType.proposal,
  );
  static const Subject bpdd7202 = Subject(
    subjectCode: 'BPDD7202',
    subjectName: 'Doctoral Research - 2 (Thesis)',
    subjectType: SubjectType.thesis,
  );
  static const Subject bpdd7203_1 = Subject(
    subjectCode: 'BPDD7203-1',
    subjectName: 'Doctoral Research - 1 (Proposal)',
    subjectType: SubjectType.proposal,
  );
  static const Subject bpdd7203_2 = Subject(
    subjectCode: 'BPDD7203-2',
    subjectName: 'Doctoral Research - 2 (Thesis)',
    subjectType: SubjectType.thesis,
  );
  static const Subject aprp7204_1 = Subject(
    subjectCode: 'APRP7204-1',
    subjectName: 'Thesis - Proposal',
    subjectType: SubjectType.proposal,
  );
  static const Subject aprp7204_2 = Subject(
    subjectCode: 'APRP7204-2',
    subjectName: 'Thesis - Report',
    subjectType: SubjectType.thesis,
  );
  static const Subject hpdt7100_1 = Subject(
    subjectCode: 'HPDT7100-1',
    subjectName: 'Dissertation (Proposal)',
    subjectType: SubjectType.proposal,
  );
  static const Subject hpdt7100_2 = Subject(
    subjectCode: 'HPDT7100-2',
    subjectName: 'Dissertation (Report Writing)',
    subjectType: SubjectType.thesis,
  );
  static const Subject hpes7023 = Subject(
    subjectCode: 'HPES7023',
    subjectName: 'Seminar: Research Proposal',
    subjectType: SubjectType.proposal,
  );
  static const Subject hpes7033 = Subject(
    subjectCode: 'HPES7033',
    subjectName: 'Doctoral Seminar: Research Report',
    subjectType: SubjectType.thesis,
  );
  static const Subject hpec8452_1 = Subject(
    subjectCode: 'HPEC8452-1',
    subjectName: 'Proposal in Early Childhood Education',
    subjectType: SubjectType.proposal,
  );
  static const Subject hpec8452_2 = Subject(
    subjectCode: 'HPEC8452-2',
    subjectName: 'Thesis in Early Childhood Education',
    subjectType: SubjectType.thesis,
  );
  static const Subject npnd7201_2 = Subject(
    subjectCode: 'NPND7201-2',
    subjectName: 'Dissertation (Proposal)',
    subjectType: SubjectType.proposal,
  );
  static const Subject npnd7201_6 = Subject(
    subjectCode: 'NPND7201-6',
    subjectName: 'Dissertation (Thesis)',
    subjectType: SubjectType.thesis,
  );
  static const Subject sppd7103 = Subject(
    subjectCode: 'SPPD7103',
    subjectName: 'Proposal Defense (Science)',
    subjectType: SubjectType.proposal,
  );
  static const Subject spts7103 = Subject(
    subjectCode: 'SPTS7103',
    subjectName: 'Thesis (Science)',
    subjectType: SubjectType.thesis,
  );
  static const Subject cppd7103 = Subject(
    subjectCode: 'CPPD7103',
    subjectName: 'Proposal Defense (Information Technology)',
    subjectType: SubjectType.proposal,
  );
  static const Subject cpts7103 = Subject(
    subjectCode: 'CPTS7103',
    subjectName: 'Thesis (Information Technology)',
    subjectType: SubjectType.thesis,
  );

  // Master & Postgraduate Diploma Subjects
  static const Subject bmpp6106 = Subject(
    subjectCode: 'BMPP6106',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject amkp5217 = Subject(
    subjectCode: 'AMKP5217',
    subjectName: 'Research Project',
    subjectType: SubjectType.project,
  );
  static const Subject hmes5266 = Subject(
    subjectCode: 'HMES5266',
    subjectName: 'Research in English Studies II',
    subjectType: SubjectType.project,
  );
  static const Subject amst5106 = Subject(
    subjectCode: 'AMST5106',
    subjectName: 'Kertas Projek',
    subjectType: SubjectType.project,
  );
  static const Subject amcw5103 = Subject(
    subjectCode: 'AMCW5103',
    subjectName: 'Counselling Research Project',
    subjectType: SubjectType.project,
  );
  static const Subject hpgd4606 = Subject(
    subjectCode: 'HPGD4606',
    subjectName: 'Practicum',
    subjectType: SubjectType.practicum,
  );
  static const Subject hmer6016 = Subject(
    subjectCode: 'HMER6016',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject hmcd6307 = Subject(
    subjectCode: 'HMCD6307',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject hmml5516 = Subject(
    subjectCode: 'HMML5516',
    subjectName: 'Kertas Projek',
    subjectType: SubjectType.project,
  );
  static const Subject hmet7236 = Subject(
    subjectCode: 'HMET7236',
    subjectName: 'Project Paper',
    subjectType: SubjectType.project,
  );
  static const Subject hmec5516 = Subject(
    subjectCode: 'HMEC5516',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject smfm5256 = Subject(
    subjectCode: 'SMFM5256',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject smop5206 = Subject(
    subjectCode: 'SMOP5206',
    subjectName: 'Project',
    subjectType: SubjectType.project,
  );
  static const Subject smqp5106 = Subject(
    subjectCode: 'SMQP5106',
    subjectName: "Master's Project",
    subjectType: SubjectType.project,
  );
  static const Subject empp5203 = Subject(
    subjectCode: 'EMPP5203',
    subjectName: "Master's Project I",
    subjectType: SubjectType.project,
  );
  static const Subject empp5204 = Subject(
    subjectCode: 'EMPP5204',
    subjectName: "Master's Project II",
    subjectType: SubjectType.project,
  );
  static const Subject mmrp7226 = Subject(
    subjectCode: 'MMRP7226',
    subjectName: 'Research Project',
    subjectType: SubjectType.project,
  );
  static const Subject nmrp5203 = Subject(
    subjectCode: 'NMRP5203',
    subjectName: 'Research Project 1',
    subjectType: SubjectType.project,
  );
  static const Subject nmrp5306 = Subject(
    subjectCode: 'NMRP5306',
    subjectName: 'Research Project 2',
    subjectType: SubjectType.project,
  );
  static const Subject cmpj6103 = Subject(
    subjectCode: 'CMPJ6103',
    subjectName: 'Master Project Paper I',
    subjectType: SubjectType.project,
  );
  static const Subject cmpj6206 = Subject(
    subjectCode: 'CMPJ6206',
    subjectName: 'Master Project Paper II',
    subjectType: SubjectType.project,
  );
  static const Subject cmpj6106 = Subject(
    subjectCode: 'CMPJ6106',
    subjectName: 'Master Project',
    subjectType: SubjectType.project,
  );
  static const Subject cmmp6003 = Subject(
    subjectCode: 'CMMP6003',
    subjectName: 'Data Science Project I',
    subjectType: SubjectType.project,
  );
  static const Subject cmmp6106 = Subject(
    subjectCode: 'CMMP6106',
    subjectName: 'Data Science Project II',
    subjectType: SubjectType.project,
  );

  static const List<Subject> allSubjects = [
    bpdd7201,
    bpdd7202,
    bpdd7203_1,
    bpdd7203_2,
    aprp7204_1,
    aprp7204_2,
    hpdt7100_1,
    hpdt7100_2,
    hpes7023,
    hpes7033,
    hpec8452_1,
    hpec8452_2,
    npnd7201_2,
    npnd7201_6,
    sppd7103,
    spts7103,
    cppd7103,
    cpts7103,
    bmpp6106,
    amkp5217,
    hmes5266,
    amst5106,
    amcw5103,
    hpgd4606,
    hmer6016,
    hmcd6307,
    hmml5516,
    hmet7236,
    hmec5516,
    smfm5256,
    smop5206,
    smqp5106,
    empp5203,
    empp5204,
    mmrp7226,
    nmrp5203,
    nmrp5306,
    cmpj6103,
    cmpj6206,
    cmpj6106,
    cmmp6003,
    cmmp6106,
  ];

  // ===========================================================================
  // PROGRAMME SUBJECT MAPPINGS
  // ===========================================================================

  static const List<ProgrammeSubject> programmeSubjects = [
    // DBA
    ProgrammeSubject(programmeSubjectId: 'PS-DBA-1', programmeId: 'PRG-DBA', subjectCode: 'BPDD7201', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-DBA-2', programmeId: 'PRG-DBA', subjectCode: 'BPDD7202', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(BA)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDBA-1', programmeId: 'PRG-PHD-BA', subjectCode: 'BPDD7203-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDBA-2', programmeId: 'PRG-PHD-BA', subjectCode: 'BPDD7203-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(ARTS)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS-1', programmeId: 'PRG-PHD-ARTS', subjectCode: 'APRP7204-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS-2', programmeId: 'PRG-PHD-ARTS', subjectCode: 'APRP7204-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(ARTS)-220
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS220-1', programmeId: 'PRG-PHD-ARTS-220', subjectCode: 'APRP7204-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS220-2', programmeId: 'PRG-PHD-ARTS-220', subjectCode: 'APRP7204-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(ARTS)-310
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS310-1', programmeId: 'PRG-PHD-ARTS-310', subjectCode: 'APRP7204-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDARTS310-2', programmeId: 'PRG-PHD-ARTS-310', subjectCode: 'APRP7204-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // EDD
    ProgrammeSubject(programmeSubjectId: 'PS-EDD-1', programmeId: 'PRG-EDD', subjectCode: 'HPDT7100-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-EDD-2', programmeId: 'PRG-EDD', subjectCode: 'HPDT7100-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(EDU)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDEDU-1', programmeId: 'PRG-PHD-EDU', subjectCode: 'HPES7023', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDEDU-2', programmeId: 'PRG-PHD-EDU', subjectCode: 'HPES7033', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(ECE)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDECE-1', programmeId: 'PRG-PHD-ECE', subjectCode: 'HPEC8452-1', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDECE-2', programmeId: 'PRG-PHD-ECE', subjectCode: 'HPEC8452-2', subjectRole: 'THESIS', sequenceOrder: 2),
    // DN
    ProgrammeSubject(programmeSubjectId: 'PS-DN-1', programmeId: 'PRG-DN', subjectCode: 'NPND7201-2', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-DN-2', programmeId: 'PRG-DN', subjectCode: 'NPND7201-6', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(SC)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDSC-1', programmeId: 'PRG-PHD-SC', subjectCode: 'SPPD7103', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDSC-2', programmeId: 'PRG-PHD-SC', subjectCode: 'SPTS7103', subjectRole: 'THESIS', sequenceOrder: 2),
    // PHD(IT)
    ProgrammeSubject(programmeSubjectId: 'PS-PHDIT-1', programmeId: 'PRG-PHD-IT', subjectCode: 'CPPD7103', subjectRole: 'PROPOSAL', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PHDIT-2', programmeId: 'PRG-PHD-IT', subjectCode: 'CPTS7103', subjectRole: 'THESIS', sequenceOrder: 2),
    // Master Projects
    ProgrammeSubject(programmeSubjectId: 'PS-MBA-1', programmeId: 'PRG-MBA', subjectCode: 'BMPP6106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MM-1', programmeId: 'PRG-MM', subjectCode: 'BMPP6106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MHRM-1', programmeId: 'PRG-MHRM', subjectCode: 'BMPP6106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MCC-1', programmeId: 'PRG-MCC', subjectCode: 'AMKP5217', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MEST-1', programmeId: 'PRG-MEST', subjectCode: 'HMES5266', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MIST-1', programmeId: 'PRG-MIST', subjectCode: 'AMST5106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MC-1', programmeId: 'PRG-MC', subjectCode: 'AMCW5103', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MPSY-1', programmeId: 'PRG-MPSY', subjectCode: 'AMKP5217', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-PGDT-1', programmeId: 'PRG-PGDT', subjectCode: 'HPGD4606', subjectRole: 'PRACTICUM', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MED-1', programmeId: 'PRG-MED', subjectCode: 'HMER6016', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MIDT-1', programmeId: 'PRG-MIDT', subjectCode: 'HMCD6307', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-SPBM-1', programmeId: 'PRG-SPBM', subjectCode: 'HMML5516', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MTESL-1', programmeId: 'PRG-MTESL', subjectCode: 'HMET7236', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MECHE-1', programmeId: 'PRG-MECHE', subjectCode: 'HMEC5516', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MFM-1', programmeId: 'PRG-MFM', subjectCode: 'SMFM5256', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MOSHRM-1', programmeId: 'PRG-MOSHRM', subjectCode: 'SMOP5206', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MQM-1', programmeId: 'PRG-MQM', subjectCode: 'SMQP5106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MPM-1', programmeId: 'PRG-MPM', subjectCode: 'EMPP5203', subjectRole: 'PROJECT_1', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MPM-2', programmeId: 'PRG-MPM', subjectCode: 'EMPP5204', subjectRole: 'PROJECT_2', sequenceOrder: 2),
    ProgrammeSubject(programmeSubjectId: 'PS-MHS-1', programmeId: 'PRG-MHS', subjectCode: 'MMRP7226', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MN-1', programmeId: 'PRG-MN', subjectCode: 'NMRP5203', subjectRole: 'PROJECT_1', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MN-2', programmeId: 'PRG-MN', subjectCode: 'NMRP5306', subjectRole: 'PROJECT_2', sequenceOrder: 2),
    ProgrammeSubject(programmeSubjectId: 'PS-MIT-1', programmeId: 'PRG-MIT', subjectCode: 'CMPJ6103', subjectRole: 'PROJECT_1', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MIT-2', programmeId: 'PRG-MIT', subjectCode: 'CMPJ6206', subjectRole: 'PROJECT_2', sequenceOrder: 2),
    ProgrammeSubject(programmeSubjectId: 'PS-MMC-1', programmeId: 'PRG-MMC', subjectCode: 'CMPJ6106', subjectRole: 'PROJECT', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MDS-1', programmeId: 'PRG-MDS', subjectCode: 'CMMP6003', subjectRole: 'PROJECT_1', sequenceOrder: 1),
    ProgrammeSubject(programmeSubjectId: 'PS-MDS-2', programmeId: 'PRG-MDS', subjectCode: 'CMMP6106', subjectRole: 'PROJECT_2', sequenceOrder: 2),
  ];

  static Subject? getSubjectByCode(String code) {
    final clean = code.trim().toUpperCase();
    for (final s in allSubjects) {
      if (s.subjectCode.toUpperCase() == clean) return s;
    }
    return null;
  }

  static List<ProgrammeSubject> getSubjectsForProgramme(String programmeId) {
    final clean = programmeId.trim().toUpperCase();
    return programmeSubjects
        .where((ps) => ps.programmeId.toUpperCase() == clean)
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
  }
}
