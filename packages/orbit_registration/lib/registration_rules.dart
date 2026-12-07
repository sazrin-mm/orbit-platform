const registrationFaculties = <String, (String, List<String>)>{
  'FBM': (
    'Faculty of Business & Management',
    [
      'Master of Business Administration (MBA)',
      'Master of Management (MM)',
      'Master of Human Resource Management (MHRM)',
      'Doctor of Business Administration (DBA)',
      'Doctor of Philosophy (Business Administration) (PHD(BA))',
    ],
  ),
  'FSSH': (
    'Faculty of Social Sciences and Humanities',
    [
      'Master of Corporate Communication (MCC)',
      'Master of English Studies (MEST)',
      'Master of Islamic Studies (MIST)',
      'Master of Counselling (MC)',
      'Master of Psychology (MPSY)',
      'Doctor of Philosophy (Arts) (PHD (ARTS))',
      'Doctor of Philosophy (Arts) 220 Humanities (PHD (ARTS) - 220)',
      'Doctor of Philosophy (Arts) 310 Social and Behavioural Sciences (PHD (ARTS) - 310)',
    ],
  ),
  'FoE': (
    'Faculty of Education',
    [
      'Postgraduate Diploma in Teaching (PGDT)',
      'Master of Education (MEd)',
      'Master of Instructional Design and Technology (MIDT)',
      'Sarjana Pendidikan Bahasa Melayu (SPBM)',
      'Master of Education in Teaching English as a Second Language (MTSEL)',
      'Master of Early Childhood Education (MECHE)',
      'Doctor of Education (EDD)',
      'Doctor of Philosophy (Education) (PHD (EDU))',
      'Doctor of Philosophy (PhD) in Early Childhood Education (PHD(ECE))',
    ],
  ),
  'FTAS': (
    'Faculty of Technology & Applied Sciences',
    [
      'Master of Facility Management (MFM)',
      'Master of Occupational Safety and Health Risk Management (MOSHRM)',
      'Master of Quality Management (MQM)',
      'Master of Project Management (MPM)',
      'Master of Health Sciences (MHS)',
      'Master of Nursing (MN)',
      'Doctor of Nursing (DN)',
      'Doctor of Philosophy (Science) (PHD(SC))',
    ],
  ),
  'FCA': (
    'Faculty of Computing & Analytics',
    [
      'Master of Information Technology (MIT)',
      'Master of Multimedia Communication (MMC)',
      'Master in Data Science (MDS)',
      'Doctor of Philosophy (Information Technology) (PHD (IT))',
    ],
  ),
};

final _registrationEmail = RegExp(
  r"^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+@(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$",
);
final _malaysianMobile = RegExp(
  r'^(?:\+?60|0)(1(?:1[0-9]{8}|[02-46-9][0-9]{7}))$',
);
final legacyScenarioContact = RegExp(r'^\+120255501[0-9]{2}$');

bool validRegistrationEmail(String email, String category) {
  final address = email.trim().toLowerCase();
  return address.length <= 254 &&
      _registrationEmail.hasMatch(address) &&
      (category == 'external' || address.endsWith('@oum.edu.my'));
}

String? normalizeMalaysianMobile(String number) {
  final compact = number.replaceAll(RegExp(r'[\s()-]'), '');
  final match = _malaysianMobile.firstMatch(compact);
  return match == null ? null : '+60${match[1]}';
}
