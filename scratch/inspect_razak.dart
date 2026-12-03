import 'dart:io';

void main() {
  final files = [
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\canonical\services\proposal_payload_repository.dart',
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\data\mock_applications_data.dart',
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\view_models\governance_view_model.dart',
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\pgr12\pgr12_operational_workspace_modal.dart',
  ];
  for (final path in files) {
    final f = File(path);
    if (f.existsSync()) {
      final lines = f.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].contains('Ahmad Razak')) {
          print('$path: line ${i + 1}: ${lines[i].trim()}');
        }
      }
    }
  }
}
