import 'dart:io';

void main() {
  final files = [
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template\262_APP LETTER_ASSESSOR_DR NUSRAH BINTI SAMAT_HASANAH BINTI YUSOF.pdf',
    r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template\262_ACCEPTANCE_ASSESSOR_DR NUSRAH BINTI SAMAT_HASANAH BINTI YUSOF.pdf'
  ];
  for (final p in files) {
    print('=== PDF: $p ===');
    final f = File(p);
    final bytes = f.readAsBytesSync();
    // crude ascii scan
    final str = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
    print(str.substring(0, str.length > 2000 ? 2000 : str.length));
  }
}
