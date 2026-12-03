import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();

  final urls = [
    'http://127.0.0.1:8080/flutter_bootstrap.js',
    'http://127.0.0.1:8080/main.dart.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/shared/widgets/orbit_in_app_pdf_viewer_web.dart.lib.js',
    'http://127.0.0.1:8080/packages/orbit_platform/shared/widgets/orbit_in_app_pdf_viewer.dart.lib.js',
  ];

  for (final url in urls) {
    print('\n========================================');
    print('Checking: $url');
    try {
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close();
      print('Status: ${resp.statusCode}');
      print('ETag: ${resp.headers.value("etag")}');
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        print('Content length: ${body.length}');
        if (url.contains('pgr12_1_submission_modal')) {
          print('  Contains "isReadOnly) _candidateDeclared = true": ${body.contains("isReadOnly) _candidateDeclared = true") || (body.contains("isReadOnly") && body.contains("_candidateDeclared = true"))}');
          print('  Contains "_candId": ${body.contains("_candId") || body.contains("candId")}');
          print('  Contains "proposalFile: _proposalFile": ${body.contains("proposalFile")}');
        }
        if (url.contains('pgr12_1_proposal_viewer_modal')) {
          print('  Contains "OrbitInAppPdfViewer": ${body.contains("OrbitInAppPdfViewer")}');
          print('  Contains "derivePageCount": ${body.contains("derivePageCount")}');
          print('  Contains "SelectableText": ${body.contains("SelectableText")}');
        }
        if (url.contains('orbit_in_app_pdf_viewer')) {
          print('  Contains "HtmlElementView": ${body.contains("HtmlElementView")}');
          print('  Contains "createObjectUrl": ${body.contains("createObjectUrl") || body.contains("createObjectURL")}');
          print('  Contains "Blob": ${body.contains("Blob")}');
        }
      }
    } catch (e) {
      print('Error fetching $url: $e');
    }
  }

  // Also check module manifest or DDC module map to see where applications_view_model and orbit_in_app_pdf_viewer are bundled
  print('\n========================================');
  print('Searching DDC modules for applications_view_model and orbit_in_app_pdf_viewer:');
  final mainReq = await client.getUrl(Uri.parse('http://127.0.0.1:8080/main_module.bootstrap.js'));
  final mainResp = await mainReq.close();
  print('main_module.bootstrap.js status: ${mainResp.statusCode}');
  if (mainResp.statusCode == 200) {
    final bootstrapBody = await mainResp.transform(utf8.decoder).join();
    print('main_module.bootstrap.js length: ${bootstrapBody.length}');
    final lines = bootstrapBody.split('\n');
    for (final l in lines) {
      if (l.contains('orbit_in_app_pdf_viewer') || l.contains('proposal_viewer') || l.contains('applications_view_model')) {
        print('  Bootstrap reference: ${l.trim()}');
      }
    }
  }

  client.close();
}
