import 'dart:io';
import 'package:archive/archive.dart';
import 'inspect_data.dart';

void main() {
  final bytes = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\master_data\DOCTORATE MASTER DATABASE_for orbit.xlsx').readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final shared = getSharedStrings(archive);
  final rows = parseSheetRows(archive, 'xl/worksheets/sheet1.xml', shared, maxRows: 30);
  for (int i = 1; i < rows.length; i++) {
    final r = rows[i];
    if (r.isNotEmpty && r[0].trim().isNotEmpty) {
      final name = r[0];
      final id = r.length > 6 ? r[6] : '';
      final ic = r.length > 5 ? r[5] : '';
      final intake = r.length > 1 ? r[1] : '';
      final prog = r.length > 8 ? r[8] : '';
      final fac = r.length > 9 ? r[9] : '';
      final sv = r.length > 22 ? r[22] : '';
      final stage = r.length > 18 ? r[18] : '';
      print("CandidateRecord('$name', '$id', '$ic', '$intake', '$prog', '$fac', '$sv', '$stage')");
    }
  }
}
