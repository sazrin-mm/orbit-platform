import '../models/programme_level_models.dart';

/// Canonical Programme Level Registry for ORBIT.
///
/// Level 5: Master & Postgraduate Diploma
/// Level 6: Doctoral
class ProgrammeLevelRegistry {
  const ProgrammeLevelRegistry._();

  static const ProgrammeLevel level5 = ProgrammeLevel.level5;
  static const ProgrammeLevel level6 = ProgrammeLevel.level6;

  static const List<ProgrammeLevel> all = ProgrammeLevel.all;

  static ProgrammeLevel? getByCode(int levelCode) =>
      ProgrammeLevel.getByCode(levelCode);

  static bool isDoctoral(int levelCode) => levelCode == 6;
  static bool isMasterOrPgDip(int levelCode) => levelCode == 5;
}
