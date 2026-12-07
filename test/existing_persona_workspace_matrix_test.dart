import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/shell/orbit_shell.dart';

void main() {
  for (final persona in InstitutionConfig.availableProfiles) {
    testWidgets('${persona.id} retains the original workspace and profile route', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1920, 1200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(persona);
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();
      final originalRoute = tester.widget<OrbitShell>(find.byType(OrbitShell)).selectedRoute;
      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpWidget(OrbitApp(
        authenticatedProfile: persona,
        accountPage: (_) => const SizedBox.shrink(),
      ));
      await tester.pumpAndSettle();
      expect(identical(InstitutionConfig.activeProfile, persona), isTrue);
      expect(tester.widget<OrbitShell>(find.byType(OrbitShell)).selectedRoute, originalRoute);
      expect(find.byKey(const Key('switch_user_role_button')), findsNothing);
      await tester.tap(find.byTooltip('My Profile'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<OrbitShell>(find.byType(OrbitShell)).selectedRoute,
        persona.isCandidate ? 'candidate_profile' : persona.isAcademic ? 'academic_profile' : 'help_account',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
