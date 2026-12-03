import '../models/faculty_models.dart';

/// Canonical Faculty Registry for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// Contains exactly five (5) active OUM faculties.
class FacultyRegistry {
  const FacultyRegistry._();

  static const Faculty fbm = Faculty(
    facultyId: 'FAC-FBM',
    facultyCode: 'FBM',
    officialFacultyName: 'Faculty of Business & Management',
    costCentreCode: '5410',
    isActive: true,
  );

  static const Faculty fssh = Faculty(
    facultyId: 'FAC-FSSH',
    facultyCode: 'FSSH',
    officialFacultyName: 'Faculty of Social Sciences and Humanities',
    costCentreCode: '5420',
    isActive: true,
  );

  static const Faculty foe = Faculty(
    facultyId: 'FAC-FoE',
    facultyCode: 'FoE',
    officialFacultyName: 'Faculty of Education',
    costCentreCode: '5430',
    isActive: true,
  );

  static const Faculty ftas = Faculty(
    facultyId: 'FAC-FTAS',
    facultyCode: 'FTAS',
    officialFacultyName: 'Faculty of Technology & Applied Sciences',
    costCentreCode: '5440',
    isActive: true,
  );

  static const Faculty fca = Faculty(
    facultyId: 'FAC-FCA',
    facultyCode: 'FCA',
    officialFacultyName: 'Faculty of Computing & Analytics',
    costCentreCode: '5450',
    isActive: true,
  );

  /// All five (5) authoritative faculties.
  static const List<Faculty> all = [fbm, fssh, foe, ftas, fca];

  static Faculty? getById(String facultyId) {
    final clean = facultyId.trim().toUpperCase();
    for (final f in all) {
      if (f.facultyId.toUpperCase() == clean) return f;
    }
    return null;
  }

  static Faculty? getByCode(String facultyCode) {
    final clean = facultyCode.trim().toUpperCase();
    for (final f in all) {
      if (f.facultyCode.toUpperCase() == clean) return f;
    }
    return null;
  }

  static Faculty? getByCostCentre(String costCentreCode) {
    final clean = costCentreCode.trim();
    for (final f in all) {
      if (f.costCentreCode == clean) return f;
    }
    return null;
  }

  static bool isValidFacultyId(String facultyId) => getById(facultyId) != null;
  static bool isValidFacultyCode(String facultyCode) =>
      getByCode(facultyCode) != null;
}
