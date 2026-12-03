import 'dart:io';

void main() {
  print('main.dart: ${File("lib/main.dart").lastModifiedSync()}');
  print('applications_view_model.dart: ${File("lib/features/applications/view_models/applications_view_model.dart").lastModifiedSync()}');
  print('DWDS start: ${DateTime.fromMillisecondsSinceEpoch(1792815008029)}');
}
