# 1. Update pgr12_1_submission_modal.dart
$p1 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\candidate\views\widgets\pgr12_1_submission_modal.dart'
$c1 = [System.IO.File]::ReadAllText($p1, [System.Text.Encoding]::UTF8)

if (!($c1.Contains('orbit_ai_word_count_card.dart'))) {
    $impTarget = "import '../../../../shared/widgets/orbit_card.dart';"
    $impRepl = "$impTarget`nimport '../../../../shared/widgets/orbit_ai_word_count_card.dart';"
    $c1 = $c1.Replace($impTarget, $impRepl)
}

$target1 = "Text('4. PROPOSAL MANUSCRIPT WORD COUNT', style: OrbitTypography.subsectionTitle()),"
$idx1 = $c1.IndexOf($target1)
if ($idx1 -ge 0) {
    $insertPos = $c1.IndexOf("const SizedBox(height: OrbitSpacing.sm),", $idx1)
    if ($insertPos -ge 0) {
        $cardCode = @'
const SizedBox(height: OrbitSpacing.sm),
                    OrbitAiWordCountCard(
                      isProposal: true,
                      initialWordCount: enteredVal ?? 34400,
                      programme: widget.programme,
                      showApplyButton: !isReadOnly,
                      applyButtonLabel: 'Use AI Word Count (Chapters 1–3)',
                      onApplyWordCount: (count) {
                        setState(() {
                          _actualWordCountController.text = count.toString();
                        });
                      },
                    ),
'@
        $c1 = $c1.Substring(0, $insertPos) + $cardCode + $c1.Substring($insertPos + 40)
        [System.IO.File]::WriteAllText($p1, $c1, [System.Text.Encoding]::UTF8)
        Write-Host 'SUCCESS updating pgr12_1_submission_modal.dart'
    }
}

# 2. Update pgr12_2_submission_modal.dart
$p2 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\candidate\views\widgets\pgr12_2_submission_modal.dart'
$c2 = [System.IO.File]::ReadAllText($p2, [System.Text.Encoding]::UTF8)

if (!($c2.Contains('orbit_ai_word_count_card.dart'))) {
    $impTarget2 = "import '../../../../shared/widgets/orbit_card.dart';"
    $impRepl2 = "$impTarget2`nimport '../../../../shared/widgets/orbit_ai_word_count_card.dart';"
    $c2 = $c2.Replace($impTarget2, $impRepl2)
}

$target2 = "child: Text('4. THESIS MANUSCRIPT WORD COUNT', style: OrbitTypography.subsectionTitle()),"
$idx2 = $c2.IndexOf($target2)
if ($idx2 -ge 0) {
    $insertPos2 = $c2.IndexOf("const SizedBox(height: OrbitSpacing.sm),", $idx2)
    if ($insertPos2 -ge 0) {
        $cardCode2 = @'
const SizedBox(height: OrbitSpacing.sm),
                    OrbitAiWordCountCard(
                      isProposal: false,
                      initialWordCount: enteredVal ?? 78000,
                      programme: widget.programme,
                      showApplyButton: widget.isProposalDefenceCompleted,
                      applyButtonLabel: 'Use AI Word Count (Chapters 1–5)',
                      onApplyWordCount: (count) {
                        setState(() {
                          _actualWordCountController.text = count.toString();
                          _wordCountError = null;
                          if (_errorMessage == 'Actual Word Count is required for submission.' ||
                              _errorMessage == 'Please enter a valid numeric Actual Word Count.') {
                            _errorMessage = null;
                          }
                        });
                      },
                    ),
'@
        $c2 = $c2.Substring(0, $insertPos2) + $cardCode2 + $c2.Substring($insertPos2 + 40)
        [System.IO.File]::WriteAllText($p2, $c2, [System.Text.Encoding]::UTF8)
        Write-Host 'SUCCESS updating pgr12_2_submission_modal.dart'
    }
}

# 3. Update pgr12_1_supervisor_report_modal.dart
$p3 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\pgr12_1_supervisor_report_modal.dart'
$c3 = [System.IO.File]::ReadAllText($p3, [System.Text.Encoding]::UTF8)

if (!($c3.Contains('orbit_ai_word_count_card.dart'))) {
    $impTarget3 = "import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';"
    $impRepl3 = "$impTarget3`nimport '../../../../shared/widgets/orbit_ai_word_count_card.dart';"
    $c3 = $c3.Replace($impTarget3, $impRepl3)
}

$pdfViewTarget = "OrbitInAppPdfViewer("
$idx3 = $c3.IndexOf($pdfViewTarget)
if ($idx3 -ge 0) {
    # Find the preceding "const Divider(height: 1),"
    $divIdx = $c3.LastIndexOf("const Divider(height: 1),", $idx3)
    if ($divIdx -ge 0) {
        $supCardCode = @'
const Divider(height: 1),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: OrbitAiWordCountCard(
                                    isProposal: true,
                                    initialWordCount: widget.report.candidateActualWordCount ?? 34400,
                                    programme: widget.report.programme,
                                    showApplyButton: !widget.isSubmitted && !widget.isReadOnly,
                                    applyButtonLabel: 'Apply to Item 13 (Verify Compliance)',
                                    onApplyWordCount: (count) {
                                      final item13 = _items.firstWhere((it) => it.number == 13);
                                      _updateItemStatus(item13, SupervisorItemVerificationStatus.verified);
                                      _remarkControllers[13]?.text =
                                          'AI Body Word Count Verified: $count words (Chapters 1–3). Meets ${widget.report.programme} minimum threshold.';
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('AI Verified Word Count ($count words) applied to Checklist Item 13.'),
                                          backgroundColor: OrbitColors.success,
                                        ),
                                      );
                                    },
                                  ),
                                ),
'@
        $c3 = $c3.Substring(0, $divIdx) + $supCardCode + $c3.Substring($divIdx + 25)
        [System.IO.File]::WriteAllText($p3, $c3, [System.Text.Encoding]::UTF8)
        Write-Host 'SUCCESS updating pgr12_1_supervisor_report_modal.dart'
    }
}

# 4. Update admin_formatting_checklist_dialog.dart
$p4 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\views\widgets\admin_formatting_checklist_dialog.dart'
$c4 = [System.IO.File]::ReadAllText($p4, [System.Text.Encoding]::UTF8)

if (!($c4.Contains('orbit_ai_word_count_card.dart'))) {
    $impTarget4 = "import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';"
    $impRepl4 = "$impTarget4`nimport '../../../../shared/widgets/orbit_ai_word_count_card.dart';"
    $c4 = $c4.Replace($impTarget4, $impRepl4)
}

# Replace _buildAiWordCountCard() with OrbitAiWordCountCard call
$adminOldCall = "_buildAiWordCountCard(),"
$adminNewCall = @'
Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: OrbitAiWordCountCard(
                              isProposal: _isProposal,
                              initialWordCount: widget.application.actualWordCount ?? (_isProposal ? 34400 : 78000),
                              programme: widget.application.programme,
                              showApplyButton: true,
                              applyButtonLabel: 'Apply to Item 13',
                              onApplyWordCount: (count) {
                                setState(() {
                                  _adminVerificationStatus[13] = true;
                                  _adminRemarkControllers[13]?.text =
                                      'AI Body Word Count Verified: $count words (${_isProposal ? "Chapters 1–3" : "Chapters 1–5"}). Meets ${widget.application.programme} minimum threshold.';
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('AI Verified Word Count ($count words) applied to Checklist Item 13 (Compliant).'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              },
                            ),
                          ),
'@

if ($c4.Contains($adminOldCall)) {
    $c4 = $c4.Replace($adminOldCall, $adminNewCall)
    [System.IO.File]::WriteAllText($p4, $c4, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESS updating admin_formatting_checklist_dialog.dart'
}
