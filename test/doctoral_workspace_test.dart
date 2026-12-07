import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:orbit_platform/features/auth/development_account_app.dart';
import 'package:orbit_platform/features/auth/doctoral_workspace.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_profile_view.dart';
import 'package:orbit_platform/main.dart';

void main() {
  test('verified routes strip record overrides and deny other capabilities', () {
    final workspace = DoctoralWorkspace({
      'kind': 'academic',
      'name': 'Synthetic Academic',
      'reference': 'SYN-ACADEMIC',
      'capabilities': ['main_supervisor', 'examiner'],
      'candidatures': [],
      'assignments': [],
    });
    expect(workspace.permittedRoute('examiner_workspace?case=other'), 'examiner_workspace');
    expect(workspace.permittedRoute('programme_director'), 'supervision');
    expect(workspace.permittedRoute('candidate_profile'), 'supervision');
  });

  testWidgets('verified candidate enters the existing portal and profile', (tester) async {
    final token = 'c' * 43;
    await tester.pumpWidget(DevelopmentAccountApp(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          return http.Response(jsonEncode({
            'token': token,
            'profile': {'role': 'student', 'orbitProfileId': 'candidate_ahmad'},
          }), 200);
        }
        expect(request.url.path, '/api/auth/doctoral');
        expect(request.headers['authorization'], 'Bearer $token');
        return http.Response(jsonEncode({
          'kind': 'candidate',
          'reference': 'SYN-DOCTORAL-A',
          'name': 'Synthetic Doctoral Reader',
          'email': 'reader@orbit.test',
          'capabilities': [],
          'candidatures': [
            {
              'matric': 'SYN-DOCTORAL-A',
              'programme': 'Fictional Programme',
              'faculty': 'Fictional Faculty',
              'intake': 'Fictional Intake',
              'supervisors': [
                {'role': 'main_supervisor', 'name': 'Fictional Academic'},
              ],
            },
          ],
          'assignments': [],
        }), 200);
      }),
      openDoctoralWorkspace: (workspace, signOut) => OrbitApp(
        authenticatedProfile: workspace.identity,
        doctoralWorkspace: workspace,
        onSignOut: signOut,
      ),
    ));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1500, 1100);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpAndSettle();
    expect(find.text('Demo Accounts'), findsNothing);
    expect(find.text('demo_student'), findsNothing);
    await tester.enterText(find.byKey(const Key('login_identifier_input')), 'reader@orbit.test');
    await tester.enterText(find.byKey(const Key('login_password_input')), 'synthetic-password');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.byType(CandidatePortalView), findsOneWidget);
    expect(find.text('Main supervisor · Fictional Academic'), findsOneWidget);
    expect(find.textContaining('Ahmad Razak'), findsNothing);
    await tester.tap(find.byTooltip('My Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(CandidateProfileView), findsOneWidget);
    expect(find.text('reader@orbit.test'), findsOneWidget);
    expect(find.text('Examiner Workspace'), findsNothing);
  });
}
