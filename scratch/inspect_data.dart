import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';

List<String> getSharedStrings(Archive archive) {
  final strings = <String>[];
  final ssFile = archive.findFile('xl/sharedStrings.xml');
  if (ssFile == null) return strings;
  final content = utf8.decode(ssFile.content as List<int>);
  final regex = RegExp(r'<si>(.*?)</si>', dotAll: true);
  for (final match in regex.allMatches(content)) {
    final si = match.group(1)!;
    final tRegex = RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true);
    final text = tRegex.allMatches(si).map((m) => m.group(1)!).join('');
    strings.add(text);
  }
  return strings;
}

List<List<String>> parseSheetRows(Archive archive, String sheetPath, List<String> sharedStrings, {int maxRows = 15}) {
  final sheetFile = archive.findFile(sheetPath);
  if (sheetFile == null) return [];
  final content = utf8.decode(sheetFile.content as List<int>);
  final rows = <List<String>>[];
  final rowRegex = RegExp(r'<row[^>]*>(.*?)</row>', dotAll: true);
  for (final rMatch in rowRegex.allMatches(content).take(maxRows)) {
    final rowContent = rMatch.group(1)!;
    final cellRegex = RegExp(r'<c r="([A-Z]+[0-9]+)"([^>]*)>(.*?)</c>', dotAll: true);
    final cells = <String>[];
    for (final cMatch in cellRegex.allMatches(rowContent)) {
      final attr = cMatch.group(2)!;
      final inner = cMatch.group(3)!;
      final isString = attr.contains('t="s"');
      final vRegex = RegExp(r'<v>(.*?)</v>');
      final vMatch = vRegex.firstMatch(inner);
      if (vMatch != null) {
        final val = vMatch.group(1)!;
        if (isString) {
          final idx = int.tryParse(val);
          if (idx != null && idx < sharedStrings.length) {
            cells.add(sharedStrings[idx]);
          } else {
            cells.add(val);
          }
        } else {
          cells.add(val);
        }
      } else {
        final tRegex = RegExp(r'<t[^>]*>(.*?)</t>');
        final tMatch = tRegex.firstMatch(inner);
        if (tMatch != null) {
          cells.add(tMatch.group(1)!);
        } else {
          cells.add('');
        }
      }
    }
    rows.add(cells);
  }
  return rows;
}

void main() {
  final bytes = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\master_data\DOCTORATE MASTER DATABASE_for orbit.xlsx').readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final shared = getSharedStrings(archive);
  final rows = parseSheetRows(archive, 'xl/worksheets/sheet1.xml', shared, maxRows: 3);
  print('DOCTORATE MASTER DB columns count: ${rows[0].length}');
  print('DOCTORATE MASTER DB columns: ' + rows[0].join(' | '));
  print('Row 1: ' + rows[1].join(' | '));

  final bytes2 = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\master_data\PD_VIVA JAN -DEC 26.xlsx').readAsBytesSync();
  final archive2 = ZipDecoder().decodeBytes(bytes2);
  final shared2 = getSharedStrings(archive2);
  final wbFile = archive2.findFile('xl/workbook.xml');
  final wb = utf8.decode(wbFile!.content as List<int>);
  print('Workbook sheets:');
  final sheetRegex = RegExp(r'<sheet name="([^"]+)" sheetId="([^"]+)" r:id="([^"]+)"');
  for (final m in sheetRegex.allMatches(wb)) {
    print('  ${m.group(1)} (sheetId: ${m.group(2)}, rId: ${m.group(3)})');
  }

  // Let's check sheet13.xml or whichever is FOR OUMGC USE
  // Let's inspect sheets in archive2
  final sample = parseSheetRows(archive2, 'xl/worksheets/sheet13.xml', shared2, maxRows: 3);
  print('Sheet 13 header: ' + sample[0].join(' | '));
  if (sample.length > 1) {
    print('Sheet 13 row 1: ' + sample[1].join(' | '));
  }
}
