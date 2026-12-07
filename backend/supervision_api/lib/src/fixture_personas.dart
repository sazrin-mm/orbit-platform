/// Mirrors InstitutionConfig.availableProfiles. These IDs identify existing
/// development fixtures; the Flutter personas remain the capability source.
const fixturePersonaIds = {
  'manager',
  'budget_coordinator',
  'officer_munira',
  'officer_azrul',
  'officer_siti_aminah_temp',
  'supervisor_siti_rahmah',
  'supervisor_ismail_zakaria',
  'candidate_sazrin',
  'supervisor_ahmad_zaidi',
  'pd_nusrah',
  'assessor_mutalib',
  'assessor_zabeda',
  'candidate_ahmad',
  'candidate_siti_hajar',
  'candidate_aisyah',
  'supervisor_hamzah',
  'co_supervisor_noraini',
  'pd_harvinder',
  'pd_nor_aziah',
  'pd_siti_mariam',
  'pd_david_wong',
  'pd_kamaruddin',
  'pd_faridah',
};

String fixtureAccountEmail(String id) => '$id@personas.orbit.test';

String fixtureVerifiedIdentifier(String id) =>
    'SYN-ORBIT-${id.toUpperCase().replaceAll('_', '-')}';

bool isFixtureAccount(
  String username,
  String email,
  String role,
  String? verified,
) =>
    role == 'member' &&
    fixturePersonaIds.contains(username) &&
    email == fixtureAccountEmail(username) &&
    verified == fixtureVerifiedIdentifier(username);
