# ORBIT Project Handover & Change Inventory (ORB-HANDOVER-005)
**Status:** ESTABLISHED & VERIFIED  
**Date/Time:** 2026-10-25T20:40:00+08:00  
**Workspace:** `C:\Users\OUM\ORBIT-Development\orbit-platform`  
**Active Git Branch:** `feature/ui-v1-wave2-supervisor-pd-core`  
**HEAD Commit:** `936e519336d2895e86585ea9ea117ddaf298dd01`  
**Preservation Package Location:** `C:\Users\OUM\ORBIT-Development\orbit-preservation-ORB-HANDOVER-005-20261025_203741`  

---

## 1. Executive Summary & Standing Safety Boundaries

1. **Safety Confirmation:**
   - No Git mutations were performed (no commit, push, merge, reset, clean, checkout).
   - No runtime processes were terminated. Running Flutter dev server (`dartvm.exe` PID 25420 on `127.0.0.1:8080`) remains active and untouched.
   - Chrome session (PID 21924 connected to `127.0.0.1:8080`) is preserved.
   - `scratch/fix_supervisor_views.dart` was NOT run or modified.
   - No browser storage reset, LevelDB modification, or reseed migrations were executed.
2. **Explicit Prohibition against Repeating R3:**
   - The R3 authorised Sazrin-only reset was executed prior to the genuine candidate proposal upload and is **LOCKED & MUST NOT BE REPEATED**.
   - No reset sentinels (`orbit_sazrin_pgr12_1_simulation_reset_v1` or `orbit_authorised_sazrin_reset_r3_executed`) may be re-triggered.
   - Sazrin's genuine proposal PDF must never be replaced, synthesized, or substituted with asset fallbacks.
3. **Reconciled Business-State Baseline:**
   - **Candidate:** Sazrin bin Mohd (`CGS-2026-PROP`)
   - **Application ID:** `APP-2026-SAZRIN-PGR12-1`
   - **Stage:** `Draft` (`waitingWith: WaitingWithParty.candidate`)
   - **Actual Word Count:** `32045` (DBA minimum 30,000 compliant)
   - **Proposal Filename:** `Proposal for PD_Sazrin Bin Mohd.pdf` (Version: `v1.0`)
   - **Reported Byte Length:** `1,003,441` bytes
   - **Reported SHA-256:** `63bfc44258d7310e1af0f0e6ac5503c0960cf303921fde8c93ebe2ab2c746f22`
   - **Browser Origin:** `http://127.0.0.1:8080/` (Chrome Profile 10)
4. **Accepted Persona Baseline:**
   - `ORB-CORE-IDENTITY-RESCUE-004 R4` persona switching was manually accepted by the PO. Preserved without modification.
5. **Pending Defect (Recorded for Future Scope):**
   - `ORB-PGR12-SUBMISSION-GATE-001`: Supervisor can currently open unsubmitted candidate draft in My Supervisees Docket and sees premature "Candidate: Compliant (Declared)" flags. This defect is logged for future work and NOT modified during this handover turn.

---

## 2. Change Inventory & Working-Tree Analysis

### A. Counts Breakdown and Discrepancy Reconciliation
- **Reported IDE Review Count:** "141 Files With Changes"
- **Actual Git Tracking Count:**
  - **Tracked modified/staged files against HEAD:** 83 files
    - Staged entries: 27 files
    - Unstaged tracked entries: 68 files (with overlap)
  - **Git Status Porcelain (Normal) Entries:** 247 items (includes untracked directory roots)
  - **Untracked non-noise project files:** 189 files (`lib/`: 72, `test/`: 54, `web/`: 3, `local_reference/`: 4, `scratch/` scripts/images: 56)
  - **Noise/Cache Exclusions:**
    - `desktop.ini` Windows shell files: 5,449 files
    - `scratch/chrome_*` browser profiles/caches: ~30,105 files
    - `scratch/storage_snapshot_20261025/`: 70 files
    - `local_reference/snapshots/`: Protected pre-reset snapshots (unmodified)
- **Reconciliation of IDE 141 Count:**
  The IDE review count of 141 represents an active editor review set (typically the 83 tracked modified files plus the 54 untracked test files plus untracked core models/services, excluding scratch and OS metadata). The filesystem and Git inventories are documented separately with complete checksum manifests.

---

## 3. Detailed File Change Inventory

| Path | Git Status | Workstream / Purpose | Multi-Workstream | Verification Evidence | Review Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `lib/config/institution_config.dart` | Staged M / Unstaged M | Core Identity Rescue (Prof. Hamzah 4 supervisees, Noraini 2) | Yes (Identity + Supervision) | Unit tests in `persona_selector_and_runtime_verification_test.dart` | Supported (Accepted Baseline) |
| `lib/design_system/orbit_colors.dart` | Unstaged M | Design system theme tokens | No | Visual rendering & widget tests | Supported |
| `lib/design_system/orbit_theme.dart` | Unstaged M | Global theme & typography tokens | No | Widget tests | Supported |
| `lib/features/applications/data/mock_applications_data.dart` | Unstaged M | Applications baseline fixture data | No | `applications_view_model_test.dart` | Supported |
| `lib/features/applications/data/pgr12_1_uat_fixture.dart` | Untracked (New) | PGR12-1 UAT mock fixture | No | `pgr12_1_editable_uat_test.dart` | Supported |
| `lib/features/applications/models/application_models.dart` | Unstaged M | ApplicationCase domain models, serialization, stage flags | Yes (Wave 1 + Persistence) | `applications_view_model_test.dart` | Supported |
| `lib/features/applications/services/application_storage_service.dart` | Untracked (New) | Durable persistence for applications & checklist | Yes (Persistence R4 + Reset guard) | Unit tests in `proposal_document_persistence_test.dart` | Supported |
| `lib/features/applications/view_models/applications_view_model.dart` | Unstaged M | PGR12-1 draft save, checklist persistence, declaration | Yes (R4 Persistence + Governance) | `proposal_document_persistence_test.dart` | Pending Verification |
| `lib/features/applications/views/applications_centre_view.dart` | Unstaged M | Applications management centre UI | No | `applications_widget_test.dart` | Supported |
| `lib/features/applications/views/widgets/application_case_workspace.dart` | Unstaged M | Case workspace container | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/application_queue_table.dart` | Unstaged M | Application queue table view | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/assign_case_modal.dart` | Unstaged M | Case assignment modal | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_academic_review_tab.dart` | Unstaged M | Academic review tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_application_tab.dart` | Unstaged M | Case application overview tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_committee_decisions_tab.dart` | Unstaged M | Governance decisions tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_communications_tab.dart` | Unstaged M | Communications tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_documents_tab.dart` | Unstaged M | Case documents tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_overview_tab.dart` | Unstaged M | Case overview summary | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_panel_nominees_tab.dart` | Unstaged M | Panel nominees tab | No | Widget tests | Supported |
| `lib/features/applications/views/widgets/case_verification_tab.dart` | Unstaged M | Verification checklist tab | No | Widget tests | Supported |
| `lib/features/candidate/data/academic_directory_repository.dart` | Staged M / Unstaged M | Candidate directory data | No | Candidate tests | Supported |
| `lib/features/candidate/data/pre_nomination_inquiry_repository.dart` | Staged A | Candidate pre-nomination inquiry repository | No | `pre_nomination_supervisor_inquiries_test.dart` | Supported |
| `lib/features/candidate/models/candidate_models.dart` | Unstaged M | Candidate domain models | No | Candidate portal tests | Supported |
| `lib/features/candidate/views/admin_candidate_360_view.dart` | Unstaged M | Admin Candidate 360 view | No | Widget tests | Supported |
| `lib/features/candidate/views/candidate_portal_view.dart` | Unstaged M | Candidate portal view & card layouts | No | `sazrin_candidate_portal_overflow_probe_test.dart` | Supported |
| `lib/features/candidate/views/widgets/candidate_supervisor_discovery_modal.dart` | Staged A | Supervisor discovery modal | No | Widget tests | Supported |
| `lib/features/candidate/views/widgets/daily_inspiration_card.dart` | Unstaged M | Daily inspiration card UI | No | Widget tests | Supported |
| `lib/features/candidate/views/widgets/orbit_emoji_widgets.dart` | Unstaged M | Emoji picker & rendering widgets | No | Widget tests | Supported |
| `lib/features/candidate/views/widgets/pgr02_submission_modal.dart` | Unstaged M | PGR02 submission modal | No | Widget tests | Supported |
| `lib/features/candidate/views/widgets/pgr12_1_submission_modal.dart` | Unstaged M | Candidate PGR12-1 draft save, checklist toggle, word count guard | Yes (R4 Persistence + Length Policy) | `sazrin_r3b_declarations_calendar_test.dart` | Pending Verification |
| `lib/features/candidate/views/widgets/pgr12_2_submission_modal.dart` | Unstaged M | PGR12-2 submission modal | No | `pgr12_2_uat_scope_regression_test.dart` | Supported |
| `lib/features/candidate/views/widgets/supervisor_details_modal.dart` | Unstaged M | Supervisor detail dialog | No | Widget tests | Supported |
| `lib/features/candidate/views/widgets/supervisor_discovery_modal.dart` | Staged M / Unstaged M | Supervisor discovery dialog | No | Widget tests | Supported |
| `lib/features/dashboard/views/widgets/efficiency_impact_section.dart` | Unstaged M | Dashboard impact section | No | Dashboard tests | Supported |
| `lib/features/dashboard/views/widgets/performance_snapshot_section.dart` | Unstaged M | Dashboard snapshot section | No | Dashboard tests | Supported |
| `lib/features/dashboard/views/widgets/team_workload_preview_card.dart` | Unstaged M | Team workload preview card | No | Dashboard tests | Supported |
| `lib/features/governance/data/mock_governance_repository.dart` | Unstaged M | Governance mock repo & MJPAU logic | No | Governance tests | Supported |
| `lib/features/governance/models/governance_gatekeeper.dart` | Unstaged M | PGC gatekeeper & hard gates | No | `governance_pgc_publication_gate_test.dart` | Supported |
| `lib/features/governance/models/governance_models.dart` | Unstaged M | Governance domain models | No | Governance tests | Supported |
| `lib/features/governance/view_models/governance_view_model.dart` | Unstaged M | Governance ViewModel & PGC cycles | No | Governance tests | Supported |
| `lib/features/governance/views/appointment_template_repository_view.dart` | Untracked (New) | Appointment templates view | No | Governance tests | Supported |
| `lib/features/governance/views/widgets/committee_paper_preview_modal.dart` | Unstaged M | Committee paper preview modal | No | Governance tests | Supported |
| `lib/features/governance/views/widgets/faculty_pgc_workspace_view.dart` | Unstaged M | Faculty PGC workspace view | No | Governance tests | Supported |
| `lib/features/programme_director/views/programme_director_action_view.dart` | Staged M / Unstaged M | PD action centre & queue | No | `pd_self_approval_guard_test.dart` | Supported |
| `lib/features/programme_director/views/widgets/pd_review_modal.dart` | Unstaged M | PD PGR12-1 review modal | No | `pgr12_1_pd_handoff_and_oumgc_staging_test.dart` | Supported |
| `lib/features/supervision/models/academic_profile_models.dart` | Staged A | Academic profile models | No | `academic_profile_and_notifications_test.dart` | Supported |
| `lib/features/supervision/models/academic_report_forms.dart` | Untracked (New) | PGR09/11/12 forms & checklist item models | Yes (Supervision + Checklist) | `academic_form_dialog_shell_test.dart` | Supported |
| `lib/features/supervision/models/academic_rubric_models.dart` | Untracked (New) | Academic rubric scoring models | No | Rubric tests | Supported |
| `lib/features/supervision/models/research_length_policy.dart` | Untracked (New) | Research length policy (DBA 30k words) | Yes (Supervision + Length Guard) | `candidate_actual_word_count_and_clipboard_test.dart` | Supported |
| `lib/features/supervision/models/supervisee_models.dart` | Untracked (New) | Supervisee domain models | No | Supervisee tests | Supported |
| `lib/features/supervision/models/supervision_capacity_policy.dart` | Unstaged M | Capacity limits (Prof 50, Assoc Prof 45) | Yes (Identity Rescue + Wave 2) | Operating Brief tests | Supported (Accepted Baseline) |
| `lib/features/supervision/views/academic_auxiliary_views.dart` | Untracked (New) | Auxiliary academic views | No | Navigation tests | Supported |
| `lib/features/supervision/views/academic_home_view.dart` | Untracked (New) | Academic home dashboard | No | Navigation tests | Supported |
| `lib/features/supervision/views/academic_profile_verification_view.dart` | Staged A | Academic profile verification view | No | `academic_profile_verification_workflow_test.dart` | Supported |
| `lib/features/supervision/views/academic_profile_view.dart` | Staged A | Academic profile view | No | Navigation tests | Supported |
| `lib/features/supervision/views/assessor_examiner_workspace_view.dart` | Untracked (New) | Assessor/Examiner joint workspace | No | Assessor tests | Supported |
| `lib/features/supervision/views/assessor_workspace_view.dart` | Untracked (New) | Assessor workspace view | No | `assessor_workspace_sazrin_pgr12_1_workstream_test.dart` | Supported |
| `lib/features/supervision/views/examiner_workspace_view.dart` | Untracked (New) | Examiner workspace view | No | Examiner tests | Supported |
| `lib/features/supervision/views/honorarium_payments_view.dart` | Untracked (New) | Honorarium payments view | No | `honorarium_policy_and_menu_label_test.dart` | Supported |
| `lib/features/supervision/views/supervisor_workspace_view.dart` | Staged M / Unstaged M | Supervisor docket & supervisee listing | Yes (Identity + PGR12 Gating) | `supervisor_workspace_tab_responsiveness_test.dart` | Pending Gate Defect |
| `lib/features/supervision/views/widgets/academic_document_viewer.dart` | Untracked (New) | Document viewer widget | Yes (Persistence R4) | `proposal_viewer_and_assessor_report_workstream_test.dart` | Pending In-App PDF |
| `lib/features/supervision/views/widgets/academic_gated_content.dart` | Untracked (New) | Gatekeeper wrapper | No | Governance tests | Supported |
| `lib/features/supervision/views/widgets/academic_rubric_scorecard.dart` | Untracked (New) | Rubric scorecard component | No | Rubric tests | Supported |
| `lib/features/supervision/views/widgets/academic_workspace_header.dart` | Untracked (New) | Workspace header component | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/admin_appointment_template_repository_dialog.dart` | Untracked (New) | Admin appointment template dialog | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/bank_account_change_modal.dart` | Untracked (New) | Bank account modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/correction_matrix_modal.dart` | Untracked (New) | Correction matrix modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/finance_reconciliation_modal.dart` | Untracked (New) | Finance reconciliation modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/oum_cv_preview_modal.dart` | Untracked (New) | CV preview modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/pgc_supervisor_suitability_modal.dart` | Untracked (New) | PGC supervisor suitability modal | No | Governance tests | Supported |
| `lib/features/supervision/views/widgets/pgr09_1_chairperson_report_modal.dart` | Untracked (New) | PGR09-1 chairperson report modal | No | Report tests | Supported |
| `lib/features/supervision/views/widgets/pgr09_examiner_report_modal.dart` | Untracked (New) | PGR09 examiner report modal | No | Report tests | Supported |
| `lib/features/supervision/views/widgets/pgr11_1_assessor_report_modal.dart` | Untracked (New) | PGR11-1 assessor report modal | No | Report tests | Supported |
| `lib/features/supervision/views/widgets/pgr11_2_chairperson_report_modal.dart` | Untracked (New) | PGR11-2 chairperson report modal | No | Report tests | Supported |
| `lib/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart` | Untracked (New) | Proposal viewer modal | Yes (R4 PDF Viewer) | Unit tests in `proposal_viewer_and_assessor_report_workstream_test.dart` | Incomplete (Text Only) |
| `lib/features/supervision/views/widgets/pgr12_1_supervisor_endorsement_modal.dart` | Unstaged M | Supervisor endorsement modal | Yes (Supervision + PGR12 Endorsement) | `sazrin_pgr12_1_supervisor_endorsement_test.dart` | Supported |
| `lib/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart` | Untracked (New) | Supervisor report modal | No | Supervision tests | Supported |
| `lib/features/supervision/views/widgets/pgr12_2_supervisor_report_modal.dart` | Untracked (New) | Supervisor report modal PGR12-2 | No | Supervision tests | Supported |
| `lib/features/supervision/views/widgets/pre_nomination_inquiries_view.dart` | Staged A | Pre-nomination inquiries view | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/request_deadline_extension_modal.dart` | Untracked (New) | Deadline extension modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/research_ethics_dossier_modal.dart` | Untracked (New) | Ethics dossier modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/supervisee_detail_drawer.dart` | Unstaged M | Supervisee drawer details | Yes (Identity + Supervisees) | `sazrin_drawer_width_and_pgr12_1_route_test.dart` | Supported |
| `lib/features/supervision/views/widgets/supervision_meeting_modal.dart` | Untracked (New) | Supervision meeting modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/supervisor_admin_chat_modal.dart` | Untracked (New) | Supervisor admin chat modal | No | Widget tests | Supported |
| `lib/features/supervision/views/widgets/supervisor_progress_verification_modal.dart` | Untracked (New) | Supervisor progress verification modal | No | Widget tests | Supported |
| `lib/features/workload/view_models/workload_view_model.dart` | Unstaged M | Workload metrics & calculations | No | Workload tests | Supported |
| `lib/main.dart` | Staged M / Unstaged M | App entrypoint, providers, theme | Yes (Wave 1 + Core Identity Rescue) | `persona_switch_global_dropdown_e2e_test.dart` | Supported (Accepted Baseline) |
| `lib/canonical/*` (All services/registries) | Untracked (New) | Canonical phase 2 registries & proposal payload repo | Yes (R4 Persistence + Registry) | `proposal_document_persistence_test.dart` | Supported |
| `lib/shared/services/file_service/*` | Unstaged M | File preview, platform file, web download | Yes (R4 Persistence) | `pgr12_1_proposal_download_open_test.dart` | Supported |
| `lib/shared/services/history/*` | Staged A | In-app history service | No | Navigation tests | Supported |
| `lib/shared/services/notifications/*` | Staged A | Notification service | No | Notification tests | Supported |
| `lib/shared/services/shared_storage/*` | Unstaged M | Durable local storage abstraction (web/stub) | Yes (R4 Persistence) | `proposal_document_persistence_test.dart` | Supported |
| `lib/shared/shell/*` | Staged M / Unstaged M | Shell, header (persona dropdown), sidebar | Yes (Core Identity Rescue R4) | Global dropdown tests | Supported (Accepted Baseline) |
| `lib/shared/widgets/academic_form_dialog_shell.dart` | Untracked (New) | Reusable dialog shell for forms | No | `academic_form_dialog_shell_test.dart` | Supported |
| `lib/shared/widgets/munira_panel.dart` | Unstaged M | AI Assistant Munira panel | No | Widget tests | Supported |
| `lib/shared/widgets/orbit_notification_panel.dart` | Staged A | Notification flyout panel | No | Widget tests | Supported |
| `lib/shared/widgets/orbit_window_modal.dart` | Unstaged M | Modal shell window wrapper | No | Widget tests | Supported |
| `pubspec.yaml`, `pubspec.lock` | Unstaged M | Project dependencies | No | Analysis | Supported |

---

## 4. Status of ORB-DOC-PERSISTENCE-001 R4 Implementation

Based on inspection of active source code (`pgr12_1_submission_modal.dart`, `applications_view_model.dart`, `application_storage_service.dart`, `pgr12_1_proposal_viewer_modal.dart`) and corresponding tests:

### Genuine Implementation Status
1. **Proposal Document Persistence (IMPLEMENTED):**
   - `ProposalPayloadRepository` reliably stores, decodes, and hashes the genuine uploaded PDF in browser durable storage under key `orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0`.
   - Hard reload hydration restores the payload from persistent storage.
2. **Checklist & Declaration Persistence in Saved Draft (PARTIALLY IMPLEMENTED / GAPS DETECTED):**
   - When the user explicitly clicks "Save Draft" (`_saveDraft()`), `proposalChecklist`, `isCandidateDeclared`, `actualWordCount`, and `documents` are passed into `ApplicationsViewModel.saveCandidatePgr12_1Draft()` and persisted to `orbit_applications_state_v1`.
   - **Gaps Identified:**
     - `_toggleChecklistItem()` calls `saveCandidateProposalChecklist()`, which updates an in-memory map. If the candidate closes the dialog or refreshes the page *without* clicking "Save Draft", individual checklist toggles are lost because they are not yet committed to durable application storage.
     - New drafts start unchecked, but if `isReadOnly` is unexpectedly true, `_candidateDeclared` defaults to `true` (line 229 of `pgr12_1_submission_modal.dart`).
3. **In-App PDF Rendering (INCOMPLETE / NOT IMPLEMENTED):**
   - `Pgr12_1ProposalViewerModal` currently only performs text stream parsing (`ProposalPayloadRepository.extractProposalPages()`) and displays extracted plain text inside `SelectableText`.
   - It also provides an external action button ("Open in New Window" / "Download / Open").
   - **Critical Gap:** The original PDF pages are NOT rendered as authentic graphical/PDF pages inside ORBIT. Extracted text and download buttons do not fulfill the PO requirement for in-app page rendering.

---

## 5. Verification Limitations & Environmental State

1. **Browser State Limitations:**
   - Chrome automation driver is unavailable; direct browser DOM inspection via subagent cannot be retried in a loop.
   - The user browser (Chrome Profile 10) holds the active session and LevelDB storage. Because Chrome is active (PID 21924), direct LevelDB file reading or alteration from outside is neither possible nor permitted.
   - Browser storage has NOT been modified or cleared by this session.
2. **Served Build State:**
   - Dev server (`dartvm.exe` PID 25420) is continuously serving on `http://127.0.0.1:8080/`.
   - No restart or reload was performed during this handover turn.
