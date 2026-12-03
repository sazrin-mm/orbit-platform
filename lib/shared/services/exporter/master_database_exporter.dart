import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Authoritative exporter for Doctorate Candidates Master Database in true XLSX and PDF formats.
class MasterDatabaseExporter {
  const MasterDatabaseExporter._();

  /// Generates a genuine OpenXML Microsoft Excel Spreadsheet (.xlsx) binary.
  static Uint8List generateXlsx(List<Map<String, String>> candidates) {
    final archive = Archive();

    // 1. [Content_Types].xml
    const contentTypesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''';
    archive.addFile(ArchiveFile('[Content_Types].xml', contentTypesXml.length, utf8.encode(contentTypesXml)));

    // 2. _rels/.rels
    const rootRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';
    archive.addFile(ArchiveFile('_rels/.rels', rootRelsXml.length, utf8.encode(rootRelsXml)));

    // 3. xl/_rels/workbook.xml.rels
    const wbRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';
    archive.addFile(ArchiveFile('xl/_rels/workbook.xml.rels', wbRelsXml.length, utf8.encode(wbRelsXml)));

    // 4. xl/workbook.xml
    const workbookXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Doctorate Candidates Master" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>''';
    archive.addFile(ArchiveFile('xl/workbook.xml', workbookXml.length, utf8.encode(workbookXml)));

    // 5. xl/styles.xml
    const stylesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="2">
    <font><sz val="11"/><name val="Calibri"/></font>
    <font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
  </fonts>
  <fills count="3">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF0F766E"/></patternFill></fill>
  </fills>
  <borders count="1">
    <border><left/><right/><top/><bottom/><diagonal/></border>
  </borders>
  <cellStyleXfs count="1">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
  </cellStyleXfs>
  <cellXfs count="2">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
  </cellXfs>
</styleSheet>''';
    archive.addFile(ArchiveFile('xl/styles.xml', stylesXml.length, utf8.encode(stylesXml)));

    // 6. xl/worksheets/sheet1.xml
    final sheetBuffer = StringBuffer();
    sheetBuffer.writeln('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    sheetBuffer.writeln('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    sheetBuffer.writeln('  <sheetData>');

    // Headers
    final headers = [
      'No',
      'Candidate Name',
      'Candidate ID',
      'IC / Passport',
      'Intake Semester',
      'Programme',
      'Faculty',
      'Main Supervisor',
      'Co-Supervisor',
      'Research Stage',
      'Period of Study',
      'Status',
      'Approved Research Title',
    ];

    sheetBuffer.writeln('    <row r="1">');
    for (int col = 0; col < headers.length; col++) {
      final cellRef = '${_getColLetter(col)}1';
      sheetBuffer.writeln('      <c r="$cellRef" s="1" t="inlineStr"><is><t>${_xmlEscape(headers[col])}</t></is></c>');
    }
    sheetBuffer.writeln('    </row>');

    // Data Rows
    int rowIdx = 2;
    for (int i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      final values = [
        '${i + 1}',
        c['name'] ?? '',
        c['id'] ?? '',
        c['ic'] ?? '',
        c['intake'] ?? '',
        c['programme'] ?? '',
        c['faculty'] ?? '',
        c['supervisor'] ?? '',
        c['coSupervisor'] ?? 'None',
        c['stage'] ?? '',
        c['periodOfStudy'] ?? '',
        c['status'] ?? '',
        c['title'] ?? '',
      ];

      sheetBuffer.writeln('    <row r="$rowIdx">');
      for (int col = 0; col < values.length; col++) {
        final cellRef = '${_getColLetter(col)}$rowIdx';
        sheetBuffer.writeln('      <c r="$cellRef" t="inlineStr"><is><t>${_xmlEscape(values[col])}</t></is></c>');
      }
      sheetBuffer.writeln('    </row>');
      rowIdx++;
    }

    sheetBuffer.writeln('  </sheetData>');
    sheetBuffer.writeln('</worksheet>');

    final sheetXml = sheetBuffer.toString();
    archive.addFile(ArchiveFile('xl/worksheets/sheet1.xml', sheetXml.length, utf8.encode(sheetXml)));

    final zipBytes = ZipEncoder().encode(archive);
    return Uint8List.fromList(zipBytes);
  }

  /// Generates a genuine PDF document for the Doctorate Candidates Master Database.
  static Future<Uint8List> generatePdf(List<Map<String, String>> candidates) async {
    final pdf = pw.Document();

    const headers = [
      'No',
      'Candidate Name',
      'Student ID',
      'Programme & Faculty',
      'Supervisory Committee',
      'Research Stage',
      'Status',
    ];

    final tableData = <List<String>>[];
    for (int i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      final supInfo = c['coSupervisor'] != null && c['coSupervisor']!.isNotEmpty
          ? '${c['supervisor']}\nCo: ${c['coSupervisor']}'
          : (c['supervisor'] ?? '-');

      tableData.add([
        '${i + 1}',
        c['name'] ?? '',
        c['id'] ?? '',
        '${c['programme'] ?? ""}\n(${c['faculty'] ?? ""})',
        supInfo,
        c['stage'] ?? '',
        c['status'] ?? 'Active',
      ]);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.teal800, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'OPEN UNIVERSITY MALAYSIA · CENTRE FOR GRADUATE STUDIES',
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'DOCTORATE CANDIDATES MASTER REGISTRY (ACTIVE COHORTS)',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Total Candidates: ${candidates.length}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Exported: 2026-11-10', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.8)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('ORBIT · Official CGS Master Database Record', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            ],
          ),
        ),
        build: (context) => [
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: tableData,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0F766E)),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellAlignment: pw.Alignment.topLeft,
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            columnWidths: {
              0: const pw.FixedColumnWidth(24),
              1: const pw.FlexColumnWidth(2.2),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(2.5),
              4: const pw.FlexColumnWidth(2.5),
              5: const pw.FlexColumnWidth(1.8),
              6: const pw.FixedColumnWidth(48),
            },
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static String _getColLetter(int colIndex) {
    if (colIndex < 26) {
      return String.fromCharCode(65 + colIndex);
    }
    final first = String.fromCharCode(65 + (colIndex ~/ 26) - 1);
    final second = String.fromCharCode(65 + (colIndex % 26));
    return '$first$second';
  }

  static String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}
