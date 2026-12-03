import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();

  final urls = [
    'http://127.0.0.1:8080/packages/orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/shared/widgets/orbit_in_app_pdf_viewer.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/shared/widgets/orbit_in_app_pdf_viewer_web.dart.lib.js',
  ];

  for (final url in urls) {
    print('\n========================================');
    print('Checking: $url');
    try {
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close();
      print('Status: ${resp.statusCode}');
      print('ETag: ${resp.headers.value("etag")}');
      print('Last-Modified: ${resp.headers.value("last-modified")}');
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        print('Content length: ${body.length}');
        if (url.contains('pgr12_1_submission_modal')) {
          print('  Contains "isReadOnly) _candidateDeclared = true": ${body.contains("isReadOnly) _candidateDeclared = true") || body.contains("isReadOnly") && body.contains("_candidateDeclared = true")}');
          print('  Contains "_candId": ${body.contains("_candId") || body.contains("candId")}');
        }
        if (url.contains('applications_view_model')) {
          print('  Contains "_candidateProposalChecklists": ${body.contains("_candidateProposalChecklists")}');
          print('  Contains "reconcileSazrinCaseIfWordCountMissing": ${body.contains("reconcileSazrinCaseIfWordCountMissing")}');
        }
        if (url.contains('pgr12_1_proposal_viewer_modal')) {
          print('  Contains "OrbitInAppPdfViewer": ${body.contains("OrbitInAppPdfViewer")}');
        }
        if (url.contains('orbit_in_app_pdf_viewer')) {
          print('  Contains "HtmlElementView": ${body.contains("HtmlElementView")}');
          print('  Contains "createObjectUrl": ${body.contains("createObjectUrl") || body.contains("createObjectURL")}');
        }
      }
    } catch (e) {
      print('Error fetching $url: $e');
    }
  }

  client.close();
}
