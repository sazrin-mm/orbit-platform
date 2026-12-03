import 'dart:convert';
import 'dart:io';

void main() async {
  final socket = await Socket.connect('127.0.0.1', 8080);
  final rawReq = 'GET /main.dart.bootstrap.js HTTP/1.1\r\nHost: 127.0.0.1:8080\r\nConnection: close\r\n\r\n';
  socket.write(rawReq);
  final resp = await socket.cast<List<int>>().transform(utf8.decoder).join();
  print('Raw response length: ${resp.length}');
  print('First 1000 chars:');
  print(resp.substring(0, resp.length > 1000 ? 1000 : resp.length));
  
  // Find where governance_view_model and applications_view_model are mentioned in bootstrap
  final gvmIdx = resp.indexOf('governance_view_model.dart.lib.js');
  print('\ngovernance_view_model in bootstrap: $gvmIdx');
  if (gvmIdx != -1) {
    print(resp.substring((gvmIdx - 100).clamp(0, resp.length), (gvmIdx + 200).clamp(0, resp.length)));
  }

  final avmIdx = resp.indexOf('applications_view_model');
  print('applications_view_model in bootstrap: $avmIdx');
  if (avmIdx != -1) {
    print(resp.substring((avmIdx - 100).clamp(0, resp.length), (avmIdx + 200).clamp(0, resp.length)));
  }
}
