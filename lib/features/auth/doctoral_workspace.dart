import 'package:flutter/material.dart';

import '../../config/institution_config.dart';
import '../../shared/widgets/orbit_card.dart';

final class DoctoralWorkspace {
  DoctoralWorkspace(Map<String, dynamic> data)
    : kind = data['kind'] as String,
      name = data['name'] as String,
      reference = data['reference'] as String,
      email = data['email'] as String?,
      capabilities = Set.unmodifiable((data['capabilities'] as List).cast<String>()),
      candidatures = List.unmodifiable((data['candidatures'] as List).cast<Map<String, dynamic>>()),
      assignments = List.unmodifiable((data['assignments'] as List).cast<Map<String, dynamic>>()) {
    if (!const {'candidate', 'academic'}.contains(kind) ||
        name.trim().isEmpty || reference.trim().isEmpty) {
      throw const FormatException('Invalid doctoral identity.');
    }
  }

  final String kind;
  final String name;
  final String reference;
  final String? email;
  final Set<String> capabilities;
  final List<Map<String, dynamic>> candidatures;
  final List<Map<String, dynamic>> assignments;

  bool get isCandidate => kind == 'candidate';
  bool get isSupervisor => capabilities.contains('main_supervisor') ||
      capabilities.contains('co_supervisor');

  List<String> get routes => isCandidate
      ? const ['candidates', 'candidate_profile', 'candidate_supervision']
      : [
          if (isSupervisor) 'supervision',
          if (capabilities.contains('programme_director')) 'programme_director',
          if (capabilities.contains('assessor')) 'assessor_workspace',
          if (capabilities.contains('examiner')) 'examiner_workspace',
          'academic_profile',
        ];

  String permittedRoute(String requested) {
    final route = requested.split('?').first;
    return routes.contains(route) ? route : routes.first;
  }

  OrbitUserProfile get identity => OrbitUserProfile(
    id: 'doctoral-$kind',
    displayName: name,
    roleTitle: isCandidate ? 'Doctoral candidate' : 'Academic',
    initials: name.characters.first,
    email: email ?? '',
    isCandidate: isCandidate,
    candidateId: isCandidate ? reference : null,
    academicId: isCandidate ? null : reference,
    isAcademic: !isCandidate,
    isSupervisor: isSupervisor,
    isProgrammeDirector: capabilities.contains('programme_director'),
    isAssessor: capabilities.contains('assessor'),
    isExaminer: capabilities.contains('examiner'),
  );
}

class DoctoralWorkspaceScope extends InheritedWidget {
  const DoctoralWorkspaceScope({
    super.key, required this.workspace, required this.route, required super.child,
  });

  final DoctoralWorkspace workspace;
  final String route;

  static DoctoralWorkspaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DoctoralWorkspaceScope>();

  @override
  bool updateShouldNotify(DoctoralWorkspaceScope oldWidget) =>
      oldWidget.workspace != workspace || oldWidget.route != route;
}

class DoctoralWorkspaceRecords extends StatelessWidget {
  const DoctoralWorkspaceRecords({super.key, required this.scope});

  final DoctoralWorkspaceScope scope;

  @override
  Widget build(BuildContext context) {
    final data = scope.workspace;
    final route = scope.route;
    final roleFilter = switch (route) {
      'supervision' => const {'main_supervisor', 'co_supervisor'},
      'programme_director' => const {'programme_director'},
      'assessor_workspace' => const {'assessor'},
      'examiner_workspace' => const {'examiner'},
      _ => const <String>{},
    };
    final title = switch (route) {
      'candidates' => 'Candidate Portal',
      'candidate_profile' => 'Candidate Profile',
      'candidate_supervision' => 'Candidate Supervision',
      'academic_profile' => 'Academic Profile',
      'supervision' => 'Supervisor Workspace',
      'programme_director' => 'Programme Director Workspace',
      'assessor_workspace' => 'Assessor Workspace',
      'examiner_workspace' => 'Examiner Workspace',
      _ => 'Doctoral records',
    };
    final records = data.isCandidate
        ? data.candidatures
        : data.assignments.where((entry) => roleFilter.contains(entry['role'])).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        OrbitCard(title: title, subtitle: data.name, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.reference),
            if (route == 'candidate_profile' && data.email != null)
              Text(data.email!),
          ],
        )),
        if (records.isEmpty && route != 'academic_profile')
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('No verified records are available for this workspace.'),
          ),
        for (final record in records)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OrbitCard(
              title: (record['full_name'] ?? record['programme']) as String,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (key, label) in const [
                    ('matric', 'Matric'),
                    ('programme', 'Programme'),
                    ('faculty', 'Faculty'),
                    ('intake', 'Intake'),
                    ('recorded_status', 'Recorded status'),
                    ('recorded_stage', 'Recorded stage'),
                    ('recorded_progress', 'Recorded progress'),
                    ('case_reference', 'Case reference'),
                  ])
                    if (record[key] case final String value) Text('$label · $value'),
                  for (final supervisor in (record['supervisors'] as List? ?? const []))
                    Text('${supervisor['role'] == 'main_supervisor' ? 'Main supervisor' : 'Co-supervisor'} · ${supervisor['name']}'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
