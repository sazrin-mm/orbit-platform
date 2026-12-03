import 'dart:io';

void main() {
  final file = File('lib/features/supervision/views/supervisor_workspace_view.dart');
  var content = file.readAsStringSync();

  // 1. Fix line 556: proposedAssessorNominees fallback
  content = content.replaceFirst(
    '''                                              governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
                                            );
                                          }).toList()
                                        : app.actualWordCount,
                                  ),''',
    '''                                              governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
                                            );
                                          }).toList()
                                        : null,
                                  ),''',
  );

  // 2. Add candidateActualWordCount to line 604 (PGR12-2)
  content = content.replaceFirst(
    '''formattingChecklistDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                                   ),
                                   onSubmit: (r) {
                                     widget.viewModel.supervisorEndorsePgr12_2(''',
    '''formattingChecklistDocumentName: app.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                                     candidateActualWordCount: app.actualWordCount,
                                   ),
                                   onSubmit: (r) {
                                     widget.viewModel.supervisorEndorsePgr12_2(''',
  );

  // 3. Fix line 1864 PGR12-1
  content = content.replaceFirst(
    '''                                candidateActualWordCount: app.id == Pgr12_1UatFixture.fixtureId
                                    ? Pgr12_1UatFixture.syntheticUatActualWordCount
                                    : null,
                                isDraft: !isReadOnlyCase,''',
    '''                                candidateActualWordCount: app.id == Pgr12_1UatFixture.fixtureId
                                    ? Pgr12_1UatFixture.syntheticUatActualWordCount
                                    : app.actualWordCount,
                                isDraft: !isReadOnlyCase,''',
  );

  file.writeAsStringSync(content);
  print('supervisor_workspace_view.dart updated successfully');

  // Also check supervisee_detail_drawer.dart
  final drawerFile = File('lib/features/supervision/views/widgets/supervisee_detail_drawer.dart');
  var drawerContent = drawerFile.readAsStringSync();
  drawerContent = drawerContent.replaceFirst(
    '''formattingChecklistDocumentName: pgr12App?.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                          ),''',
    '''formattingChecklistDocumentName: pgr12App?.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                            candidateActualWordCount: pgr12App?.actualWordCount,
                          ),''',
  );
  drawerContent = drawerContent.replaceFirst(
    '''formattingChecklistDocumentName: pendingApp.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                              ),
                              onSubmit: (r) {
                                widget.viewModel.supervisorEndorsePgr12_2(''',
    '''formattingChecklistDocumentName: pendingApp.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                                candidateActualWordCount: pendingApp.actualWordCount,
                              ),
                              onSubmit: (r) {
                                widget.viewModel.supervisorEndorsePgr12_2(''',
  );
  drawerContent = drawerContent.replaceFirst(
    '''supervisorAffiliation: AcademicProfileRepository.getProfileByName(widget.supervisorName).faculty,
                                isDraft: !isReadOnlyCase,''',
    '''supervisorAffiliation: AcademicProfileRepository.getProfileByName(widget.supervisorName).faculty,
                                candidateActualWordCount: pendingApp.actualWordCount,
                                isDraft: !isReadOnlyCase,''',
  );
  drawerFile.writeAsStringSync(drawerContent);
  print('supervisee_detail_drawer.dart updated successfully');
}
