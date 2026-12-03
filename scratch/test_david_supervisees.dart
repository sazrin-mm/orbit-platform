import 'dart:io';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';

void main() {
  final vm = ApplicationsViewModel(initialApplications: getMockApplications());
  final supervisees = vm.getDynamicSupervisees('Prof. Dr. David Wong');
  print('Supervisees count for Prof. Dr. David Wong: ${supervisees.length}');
  for (final s in supervisees) {
    print('  - ${s.name} (${s.candidateId})');
  }

  final resolved = OrganisationalAssignmentResolver.resolveAcademicId(
    name: 'Prof. Dr. David Wong',
    academicId: 'pd_david_wong',
  );
  print('Resolved ID for name Prof. Dr. David Wong and academicId pd_david_wong: $resolved');
}
