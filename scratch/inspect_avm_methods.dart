import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse('http://127.0.0.1:8080/packages/orbit_platform/features/applications/view_models/applications_view_model.dart.lib.js'));
  final resp = await req.close();
  final body = await resp.transform(utf8.decoder).join();
  client.close();

  // Find class ApplicationsViewModel
  final classPos = body.indexOf('class ApplicationsViewModel');
  print('class ApplicationsViewModel found at: $classPos');
  
  // Find where ApplicationsViewModel methods are defined
  // In DDC, methods are inside the class or added to prototype: dart.addTypeTests, dart.setMethodSignature, etc.
  final protoPos = body.indexOf('dart.setMethodSignature(applications_view_model.ApplicationsViewModel');
  if (protoPos != -1) {
    print('Method signature found at $protoPos:');
    print(body.substring(protoPos, (protoPos + 1000).clamp(0, body.length)));
  }

  // Check methods starting with clear
  print('Does body have clearState: ${body.contains("clearState")}');
  print('Does body have clearSelection: ${body.contains("clearSelection")}');
  print('Does body have closeCaseWorkspace: ${body.contains("closeCaseWorkspace")}');
}
