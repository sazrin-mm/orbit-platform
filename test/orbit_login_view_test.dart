import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/views/orbit_login_view.dart';
import 'package:orbit_platform/shared/widgets/orbit_reset_password_modal.dart';

const _identifier = Key('login_identifier_input');
const _password = Key('login_password_input');
const _submit = Key('login_submit_button');
const _remembered = 'orbit_login_remembered_demo_account';

void main() {
  late OrbitUserProfile originalProfile;

  setUp(() {
    originalProfile = InstitutionConfig.activeProfile;
    SharedStorageService.remove(_remembered);
  });

  tearDown(() {
    SharedStorageService.remove(_remembered);
    InstitutionConfig.setActiveProfile(originalProfile);
  });

  for (final (name, size, layout) in [
    ('desktop', const Size(1440, 900), 1.25),
    ('tablet', const Size(768, 1024), 1.25),
    ('mobile with large text', const Size(360, 720), 1.6),
  ]) {
    testWidgets('$name keeps login actions reachable without overflow', (
      tester,
    ) async {
      _setViewport(tester, size);
      await _mount(tester, textScale: layout);
      expect(find.text('ORBIT – OUM Graduate Centre'), findsOneWidget);
      expect(find.text('OUM'), findsOneWidget);
      for (final target in [
        find.byKey(_identifier),
        find.byKey(_password),
        find.text('Remember Me'),
        find.text('Forgot Password?'),
        find.byKey(_submit),
        find.text('Create Account'),
      ]) {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
      }
    });
  }

  testWidgets('hides password initially and toggles visibility', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 900));
    await _mount(tester);
    EditableText field() => tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(_password),
        matching: find.byType(EditableText),
      ),
    );
    expect(field().controller.text, isEmpty);
    expect(field().obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(field().obscureText, isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();
    expect(field().obscureText, isTrue);
  });

  testWidgets('validates fields and remembers only a known demo account', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 900));
    OrbitUserProfile? opened;
    await _mount(tester, onSignedIn: (profile) => opened = profile);
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    expect(find.text('Enter an email address or student ID.'), findsOneWidget);
    expect(find.text('Enter a test password.'), findsOneWidget);
    await tester.enterText(find.byKey(_identifier), 'unknown@example.test');
    await tester.enterText(find.byKey(_password), 'test input');
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    expect(opened, isNull);
    expect(find.textContaining('Choose a demo account'), findsOneWidget);

    final candidate = InstitutionConfig.candidateSazrinProfile;
    await tester.enterText(find.byKey(_identifier), candidate.candidateId!);
    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    expect(opened?.id, candidate.id);
    expect(SharedStorageService.getString(_remembered), candidate.id);
    await tester.pumpWidget(const SizedBox.shrink());
    await _mount(tester);
    final identifier = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(_identifier),
        matching: find.byType(EditableText),
      ),
    );
    final password = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(_password),
        matching: find.byType(EditableText),
      ),
    );
    expect(identifier.controller.text, candidate.email);
    expect(password.controller.text, isEmpty);
  });

  testWidgets('opens existing recovery and shows the registration notice', (
    tester,
  ) async {
    _setViewport(tester, const Size(360, 720));
    await _mount(tester);
    final forgotPassword = find.byKey(const Key('login_forgot_password_link'));
    await tester.ensureVisible(forgotPassword);
    await tester.pumpAndSettle();
    await tester.tap(forgotPassword);
    await tester.pumpAndSettle();
    expect(find.byType(OrbitResetPasswordModal), findsOneWidget);
    Navigator.of(tester.element(find.byType(OrbitResetPasswordModal))).pop();
    await tester.pumpAndSettle();
    final registration = find.text('Create Account');
    await tester.ensureVisible(registration);
    await tester.pumpAndSettle();
    await tester.tap(registration);
    await tester.pumpAndSettle();
    expect(
      find.text('Account registration is not available in this preview.'),
      findsOneWidget,
    );
  });

  testWidgets('the sign-in route opens the selected demo workspace', (
    tester,
  ) async {
    _setViewport(tester, const Size(1440, 1100));
    InstitutionConfig.setActiveProfile(
      InstitutionConfig.candidateSazrinProfile,
    );
    await tester.pumpWidget(const OrbitApp(initialRoute: 'signin'));
    await tester.pumpAndSettle();
    expect(find.byType(OrbitLoginView), findsOneWidget);
    await tester.ensureVisible(find.text('Demo accounts'));
    await tester.tap(find.text('Demo accounts'));
    await tester.pumpAndSettle();
    final continueButton = find.text('Continue as demo account');
    await tester.ensureVisible(continueButton);
    await tester.pumpAndSettle();
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.byType(OrbitLoginView), findsNothing);
    expect(find.byType(CandidatePortalView), findsOneWidget);
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _mount(
  WidgetTester tester, {
  double textScale = 1.25,
  ValueChanged<OrbitUserProfile>? onSignedIn,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: OrbitLoginView(onSignedIn: onSignedIn ?? (_) {}),
    ),
  );
  await tester.pumpAndSettle();
}
