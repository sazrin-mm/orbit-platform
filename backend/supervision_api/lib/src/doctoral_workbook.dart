import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:xml/xml.dart';

const authoritativeDoctoralWorkbookHash =
    'df6e5202c1cce4fff179a3bd2d08ab9ce6051f3125093b45bd7b443c08eb5eca';

typedef DoctoralSourceRow = ({
  String sheet,
  int number,
  Map<String, String> fields,
  List<String> errors,
});

// Fixed columns for the verified snapshot. Unrelated contact, payment,
// identity-document, and assessment-result columns are deliberately excluded.
const _columns = <String, Map<String, String>>{
  'REF': {
    'A': 'programme_code',
    'B': 'programme_name',
    'C': 'programme_faculty',
    'D': 'level',
    'F': 'faculty_name',
    'G': 'faculty_code',
  },
  'DOCTORATE MASTER DB': {
    'A': 'name',
    'B': 'intake',
    'G': 'matric',
    'H': 'programme_code',
    'K': 'faculty_code',
    'L': 'status',
    'M': 'progress',
    'Q': 'email',
    'U': 'stage',
    'Y': 'main_approval',
    'Z': 'main_approval_date',
    'AC': 'main_name',
    'AF': 'main_letter',
    'AG': 'main_acceptance',
    'AH': 'main_email',
    'AK': 'co_name',
    'AM': 'co_letter',
    'AN': 'co_acceptance',
    'AO': 'co_email',
    'AP': 'co2_name',
    'AR': 'co2_letter',
    'AS': 'co2_acceptance',
    'AT': 'co2_email',
    'AY': 'assessor_approval',
    'AZ': 'assessor_approval_date',
    'BC': 'assessor1_name',
    'BE': 'assessor1_letter',
    'BF': 'assessor1_acceptance',
    'BH': 'assessor2_name',
    'BJ': 'assessor2_letter',
    'BK': 'assessor2_acceptance',
    'BM': 'assessor3_name',
    'BO': 'assessor3_letter',
    'BP': 'assessor3_acceptance',
    'DK': 'examiner_approval',
    'DL': 'examiner_approval_date',
    'DO': 'examiner1_name',
    'DQ': 'examiner1_letter',
    'DR': 'examiner1_acceptance',
    'DT': 'examiner2_name',
    'DX': 'examiner2_letter',
    'DY': 'examiner2_acceptance',
    'EA': 'examiner3_name',
    'EC': 'examiner3_letter',
    'ED': 'examiner3_acceptance',
  },
  'STAFF MASTER': {
    'A': 'faculty',
    'B': 'source_name_key',
    'C': 'name',
    'D': 'email',
  },
  'DB_SV & CO SV INT': {
    'A': 'approval_reference',
    'B': 'letter_reference',
    'C': 'recorded_date',
    'D': 'semester',
    'F': 'programme_code',
    'J': 'name',
    'K': 'appointment_role',
    'L': 'email',
    'Q': 'matric',
  },
  'DB_SV & CO SV EXT': {
    'A': 'approval_reference',
    'B': 'letter_reference',
    'C': 'recorded_date',
    'D': 'semester',
    'F': 'programme_code',
    'J': 'name',
    'K': 'email',
    'M': 'appointment_role',
    'W': 'matric',
  },
  'DB ASSESSOR': {
    'A': 'approval_reference',
    'B': 'external_letter_reference',
    'C': 'internal_letter_reference',
    'D': 'recorded_date',
    'H': 'matric',
    'K': 'programme_code',
    'L': 'intake',
    'S': 'external_name',
    'Y': 'external_email',
    'AA': 'internal_name',
    'AB': 'internal_email',
    'AG': 'status',
  },
  'DB EXAMINER': {
    'A': 'approval_reference',
    'B': 'external_letter_reference',
    'C': 'internal_letter_reference',
    'D': 'recorded_date',
    'H': 'matric',
    'J': 'programme_code',
    'K': 'intake',
    'R': 'external_name',
    'W': 'external_email',
    'Z': 'internal_name',
    'AC': 'internal_email',
    'AG': 'status',
  },
};

const _headers = <String, Map<String, String>>{
  'REF': {'A': 'CODE', 'D': 'LEVEL', 'G': 'CODE'},
  'DOCTORATE MASTER DB': {
    'A': 'STUDENT NAME',
    'G': 'STUDENT ID',
    'H': 'PROGRAMME CODE',
  },
  'STAFF MASTER': {'C': 'STANDARD NAME', 'D': 'EMAIL ADDRESS'},
  'DB_SV & CO SV INT': {'K': 'APPOINTED AS', 'Q': 'MATRIC NUMBER'},
  'DB_SV & CO SV EXT': {'M': 'APPOINTED AS', 'W': 'MATRIC NUMBER'},
  'DB ASSESSOR': {'H': 'MATRIC NO', 'S': 'EXTERNAL ASSESSOR'},
  'DB EXAMINER': {'H': 'MATRIC NO', 'Z': 'INTERNAL EXAMINER'},
};

Iterable<XmlElement> _elements(XmlNode node, String name) =>
    node.childElements.where((element) => element.name.local == name);

List<DoctoralSourceRow> readDoctoralWorkbook(Uint8List bytes) {
  if (sha256.convert(bytes).toString() != authoritativeDoctoralWorkbookHash) {
    throw const FormatException(
      'Workbook SHA-256 differs from the approved original.',
    );
  }
  final archive = ZipDecoder().decodeBytes(bytes);
  XmlDocument part(String path) {
    final entry = archive.findFile(path);
    if (entry == null) throw const FormatException('Workbook part missing.');
    return XmlDocument.parse(utf8.decode(entry.content));
  }

  final shared = _elements(
    part('xl/sharedStrings.xml').rootElement,
    'si',
  ).map(_text).toList(growable: false);
  final relationships = {
    for (final rel in _elements(
      part('xl/_rels/workbook.xml.rels').rootElement,
      'Relationship',
    ))
      rel.getAttribute('Id'): rel.getAttribute('Target'),
  };
  final workbook = part('xl/workbook.xml');
  final sheets = _elements(
    _elements(workbook.rootElement, 'sheets').single,
    'sheet',
  );
  final output = <DoctoralSourceRow>[];
  final seen = HashSet<String>();
  for (final sheet in sheets) {
    final name = sheet.getAttribute('name')!;
    final columns = _columns[name];
    if (columns == null) continue;
    if (!seen.add(name))
      throw const FormatException('Duplicate workbook sheet.');
    final target =
        relationships[sheet.attributes
            .singleWhere((a) => a.name.local == 'id')
            .value];
    if (target == null || target.contains('..'))
      throw const FormatException('Invalid worksheet reference.');
    final worksheet = part(
      target.startsWith('/') ? target.substring(1) : 'xl/$target',
    );
    final rows = _elements(
      _elements(worksheet.rootElement, 'sheetData').single,
      'row',
    );
    var headerVerified = false;
    final rowNumbers = <int>{};
    for (final row in rows) {
      final number = int.parse(row.getAttribute('r')!);
      if (!rowNumbers.add(number))
        throw const FormatException('Duplicate worksheet row.');
      final values = <String, String>{};
      final errors = <String>[];
      for (final cell in _elements(row, 'c')) {
        final position = cell.getAttribute('r')!;
        final column = position.replaceAll(RegExp(r'[0-9]'), '');
        if (!columns.containsKey(column)) continue;
        final type = cell.getAttribute('t');
        final raw = _elements(cell, 'v').singleOrNull?.innerText;
        if (type == 'e' || (raw == null && _elements(cell, 'f').isNotEmpty)) {
          errors.add(column);
          continue;
        }
        final value = switch (type) {
          's' => raw == null ? '' : shared[int.parse(raw)],
          'inlineStr' => _text(_elements(cell, 'is').single),
          _ => raw ?? '',
        };
        if (value.trim().isNotEmpty) values[column] = value;
      }
      if (number == 1) {
        headerVerified = _headers[name]!.entries.every(
          (entry) => values[entry.key]?.trim().toUpperCase() == entry.value,
        );
        if (!headerVerified)
          throw const FormatException('Approved worksheet headers differ.');
      } else if (values.isNotEmpty || errors.isNotEmpty) {
        output.add((
          sheet: name,
          number: number,
          fields: {
            for (final entry in values.entries)
              columns[entry.key]!: entry.value,
          },
          errors: errors,
        ));
      }
    }
    if (!headerVerified)
      throw const FormatException('Worksheet header missing.');
  }
  if (seen.length != _columns.length)
    throw const FormatException('Approved worksheet missing.');
  return output;
}

String _text(XmlElement element) => element.childElements
    .expand(
      (child) => child.name.local == 'r' ? _elements(child, 't') : [child],
    )
    .where((child) => child.name.local == 't')
    .map((child) => child.innerText)
    .join();
