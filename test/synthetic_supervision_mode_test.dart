import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/synthetic_supervision_panel.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';
import 'package:orbit_platform/shared/shell/orbit_shell.dart';

const _enabled = bool.fromEnvironment('ORBIT_SYNTHETIC_SUPERVISION');

void main() {
  testWidgets('workspace follows the explicit debug mode flag', (tester) async {
    await _openSupervisor(tester);
    expect(
      find.byType(SyntheticSupervisionPanel),
      _enabled ? findsOneWidget : findsNothing,
    );
    if (!_enabled) {
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
    }
  });

  testWidgets('sign-out clears all synthetic workspace credentials', (
    tester,
  ) async {
    final session = (await _openSupervisor(tester))!;
    // Populate a different workspace to verify in-memory state without HTTP.
    final token = session.tokenFor(SupervisionSurface.candidate);
    token.value = 'a' * 64;
    tester.widget<OrbitShell>(find.byType(OrbitShell)).onRouteSelected!(
      'login',
    );
    expect(token.value, isNull);
    expect(OrbitHistoryService.instance.currentEntry?.route, 'login');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: !_enabled);

  testWidgets('history navigation to sign-in also clears the credentials', (
    tester,
  ) async {
    final session = (await _openSupervisor(tester))!;
    final token = session.tokenFor(SupervisionSurface.candidate);
    token.value = 'a' * 64;
    final history = OrbitHistoryService.instance;
    final profileId = InstitutionConfig.activeProfile.id;
    history.push(route: 'login', profileId: profileId);
    history.push(route: 'supervision', profileId: profileId);
    history.pop();
    expect(token.value, isNull);
    expect(history.currentEntry?.route, 'login');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: !_enabled);

  testWidgets('switching persona clears credentials from other workspaces', (
    tester,
  ) async {
    final session = (await _openSupervisor(tester))!;
    final token = session.tokenFor(SupervisionSurface.candidate);
    token.value = 'a' * 64;
    OrbitApp.switchPersona(InstitutionConfig.candidateSazrinProfile);
    await tester.pumpAndSettle();
    expect(token.value, isNull);
    expect(
      InstitutionConfig.activeProfile.id,
      InstitutionConfig.candidateSazrinProfile.id,
    );
  }, skip: !_enabled);
}

Future<SyntheticSupervisionSession?> _openSupervisor(
  WidgetTester tester,
) async {
  tester.view.physicalSize = const Size(2400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final priorProfile = InstitutionConfig.activeProfile;
  addTearDown(() => InstitutionConfig.setActiveProfile(priorProfile));
  InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
  await tester.pumpWidget(const OrbitApp(initialRoute: 'supervision'));
  await tester.pumpAndSettle();
  return tester
      .widget<SupervisorWorkspaceView>(find.byType(SupervisorWorkspaceView))
      .syntheticSupervision;
}
