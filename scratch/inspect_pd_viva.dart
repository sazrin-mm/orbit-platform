import 'dart:io';
import 'package:archive/archive.dart';
import 'scratch/inspect_data.dart';

void main() {
  final bytes2 = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\master_data\PD_VIVA JAN -DEC 26.xlsx').readAsBytesSync();
  final archive2 = ZipDecoder().decodeBytes(bytes2);
  final shared2 = getSharedStrings(archive2);
  final rows = parseSheetRows(archive2, 'xl/worksheets/sheet13.xml', shared2, maxRows: 6);
  print('Sheet 13 (FOR OUMGC USE) rows:');
  for (int i = 0; i < rows.length; i++) {
    print('Row $i: ${rows[i].join(' | ')}');
  }
}
