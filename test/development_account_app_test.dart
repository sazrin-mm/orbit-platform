import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:orbit_platform/features/auth/development_account_app.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/views/orbit_login_view.dart';
import 'package:orbit_platform/shared/shell/orbit_shell.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_view.dart';

const profile = {
  'id': 'synthetic-identity',
  'fullName': 'Demo Research Supervisor',
  'displayName': 'Demo Research Supervisor',
  'email': 'supervisor_hamzah@personas.orbit.test',
  'username': 'supervisor_hamzah',
  'contact': '+12025550110',
  'role': 'member',
  'status': 'active',
  'category': 'staff',
  'orbitProfileId': 'supervisor_hamzah',
};
final _syntheticToken = 'a' * 43;

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  for (final (role, identity, workspace) in [
    ('student', 'candidate_ahmad', CandidatePortalView),
    ('pd', 'pd_harvinder', ProgrammeDirectorActionView),
    ('admin', 'manager', DashboardView),
    ('assessor with supervision', 'assessor_zabeda', SupervisorWorkspaceView),
  ]) {
    testWidgets('$role opens the existing workspace', (tester) async {
      await _mount(
        tester,
        MockClient((request) async {
          expect(request.url.path, '/api/auth/login');
          return reply({
            'token': _syntheticToken,
            'profile': {...profile, 'username': identity, 'orbitProfileId': identity},
          });
        }),
        viewport: const Size(1920, 1200),
      );
      await _login(tester);
      expect(find.byType(OrbitShell), findsOneWidget);
      expect(find.byType(workspace), findsOneWidget);
      expect(find.byKey(const Key('switch_user_role_button')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'authenticated login shows its workspace and own profile; logout returns to login',
    (tester) async {
      final requests = <String>[];
      await _mount(
        tester,
        MockClient((request) async {
          requests.add(request.url.path);
          if (request.url.path.endsWith('/login')) {
            final fields = jsonDecode(request.body) as Map;
            expect(fields['identifier'], 'supervisor_hamzah');
            expect(request.headers['authorization'], isNull);
            return reply({'profile': profile, 'token': _syntheticToken});
          }
          expect(request.headers['authorization'], 'Bearer $_syntheticToken');
          if (request.url.path.endsWith('/logout'))
            return reply({'signedOut': true});
          fail('Unexpected endpoint');
        }),
        viewport: const Size(1920, 1200),
      );
      expect(find.text('Demo Accounts'), findsOneWidget);
      await _login(tester);
      expect(find.byType(OrbitShell), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byKey(const Key('switch_user_role_button')), findsNothing);
      await tester.tap(find.byTooltip('My Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(AcademicProfileView), findsOneWidget);
      await tester.tap(find.byKey(const Key('global_login_page_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OrbitLoginView), findsOneWidget);
      expect(find.byType(OrbitShell), findsNothing);
      expect(requests, ['/api/auth/login', '/api/auth/logout']);
    },
  );

  testWidgets(
    'backend unavailable leaves the user signed out without mock fallback',
    (tester) async {
      await _mount(
        tester,
        MockClient((_) async => reply({'error': 'unavailable'}, 503)),
      );
      await _login(tester);
      expect(find.byType(OrbitLoginView), findsOneWidget);
      expect(
        find.textContaining('account service is unavailable'),
        findsOneWidget,
      );
      expect(find.text('Demo accounts'), findsNothing);
    },
  );

  testWidgets(
    'create account opens the development form and recovery sends no email',
    (tester) async {
      await _mount(
        tester,
        MockClient((_) async => fail('No API request expected')),
      );
      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Recovery email is unavailable'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create your ORBIT account'), findsOneWidget);
      expect(
        find.textContaining('Workspace access requires separate approval'),
        findsOneWidget,
      );
      Finder dropdown(String label) => find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(DropdownButtonFormField<String>),
        ),
        matching: find.byType(DropdownButton<String>),
      );
      await tester.tap(dropdown('Requested user category'));
      await tester.pumpAndSettle();
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('General'), findsNothing);
      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();
      expect(find.text('Academic affiliation'), findsNothing);
      expect(find.text('Use your @oum.edu.my email address.'), findsOneWidget);
      final email = find.widgetWithText(TextFormField, 'Email address');
      final emailError = find.text(
        'Change this to an @oum.edu.my email address to continue.',
      );
      await tester.enterText(email, 'demo@example.com');
      await tester.pumpAndSettle();
      expect(emailError, findsOneWidget);
      await tester.tap(dropdown('Requested user category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('External applicant').last);
      await tester.pumpAndSettle();
      expect(emailError, findsNothing);
      expect(find.text('Academic affiliation'), findsOneWidget);
      await tester.tap(dropdown('Requested user category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Staff').last);
      await tester.pumpAndSettle();
      expect(emailError, findsOneWidget);
      expect(find.text('Academic affiliation'), findsNothing);
      await tester.enterText(email, 'demo@oum.edu.my');
      await tester.pumpAndSettle();
      expect(emailError, findsNothing);

      final category = dropdown('Requested user category');
      await tester.tap(category);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Student').last);
      await tester.pumpAndSettle();
      expect(find.text('Academic affiliation'), findsOneWidget);

      final faculty = dropdown('Faculty (optional)');
      await tester.ensureVisible(faculty);
      await tester.tap(faculty);
      await tester.pumpAndSettle();
      expect(find.text('FBM'), findsOneWidget);
      Color? badgeColor(String code) =>
          tester.widget<Text>(find.text(code).last).style?.color;
      expect(
        {for (final code in ['FBM', 'FSSH', 'FoE', 'FTAS', 'FCA']) badgeColor(code)},
        hasLength(5),
      );
      await tester.tap(find.text('Faculty of Business & Management').last);
      await tester.pumpAndSettle();

      final programme = dropdown('Programme (optional)');
      await tester.ensureVisible(programme);
      await tester.tap(programme);
      await tester.pumpAndSettle();
      expect(find.text('MBA'), findsOneWidget);
      expect(find.text('Master of Business Administration').last, findsOneWidget);
      expect(find.text('Master of Corporate Communication'), findsNothing);
      await tester.tap(find.text('Master of Business Administration').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(faculty);
      await tester.tap(faculty);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Faculty of Social Sciences and Humanities').last);
      await tester.pumpAndSettle();
      expect(find.text('Master of Business Administration'), findsNothing);
      await tester.ensureVisible(programme);
      await tester.tap(programme);
      await tester.pumpAndSettle();
      expect(find.text('Master of Corporate Communication').last, findsOneWidget);
      await tester.tap(find.text('Master of Corporate Communication').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(faculty);
      await tester.tap(faculty);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Faculty of Education').last);
      await tester.pumpAndSettle();
      expect(find.text('Master of Corporate Communication'), findsNothing);
      await tester.ensureVisible(programme);
      await tester.tap(programme);
      await tester.pumpAndSettle();
      expect(find.text('Postgraduate Diploma in Teaching'), findsWidgets);
      expect(find.text('Doctor of Education'), findsWidgets);
      expect({badgeColor('PGDT'), badgeColor('MEd'), badgeColor('EDD')}, hasLength(3));
      expect(badgeColor('SPBM'), badgeColor('MEd'));
      await tester.tap(find.text('Postgraduate Diploma in Teaching').last);
      await tester.pumpAndSettle();

      for (final (name, programmeName, previousProgramme) in [
        (
          'Faculty of Technology & Applied Sciences',
          'Master of Facility Management',
          'Postgraduate Diploma in Teaching',
        ),
        (
          'Faculty of Computing & Analytics',
          'Master in Data Science',
          'Master of Facility Management',
        ),
      ]) {
        await tester.ensureVisible(faculty);
        await tester.tap(faculty);
        await tester.pumpAndSettle();
        await tester.tap(find.text(name).last);
        await tester.pumpAndSettle();
        expect(find.text(previousProgramme), findsNothing);
        await tester.ensureVisible(programme);
        await tester.tap(programme);
        await tester.pumpAndSettle();
        expect(find.text(previousProgramme), findsNothing);
        if (programmeName == 'Master in Data Science') {
          expect(find.text('PHD (IT)'), findsOneWidget);
        }
        await tester.tap(find.text(programmeName).last);
        await tester.pumpAndSettle();
        expect(find.text(programmeName), findsOneWidget);
      }

      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Admin').last);
      await tester.pumpAndSettle();
      expect(find.text('Academic affiliation'), findsNothing);
      await tester.tap(category);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Student').last);
      await tester.pumpAndSettle();
      expect(find.text('No faculty selected'), findsOneWidget);
      expect(find.text('Master in Data Science'), findsNothing);
    },
  );
}

Future<void> _mount(WidgetTester tester, http.Client client, {
  Size viewport = const Size(1500, 1100),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = viewport;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    DevelopmentAccountApp(
      client: client,
      openWorkspace: (profile, page, signOut) => OrbitApp(
        authenticatedProfile: profile,
        accountPage: page,
        onSignOut: signOut,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('login_identifier_input')),
    'supervisor_hamzah',
  );
  await tester.enterText(
    find.byKey(const Key('login_password_input')),
    'synthetic-password-example',
  );
  await tester.tap(find.byKey(const Key('login_submit_button')));
  await tester.pumpAndSettle();
}
