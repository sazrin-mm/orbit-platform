# ORBIT SYSTEM ARCHITECTURE
## Canonical Data Relationships, Operational Processes & Application-Wide Reconciliation

**Document Version:** 2B.1 (Phase 2B Baseline — Closed)
**Effective Date:** 27 September 2026
**Status:** Approved & Closed Canonical Baseline
**Companion Document:** `local_reference/reference_centre/ORBIT_CANONICAL_REFERENCE.md`

---

> **PURPOSE DISTINCTION**
>
> | Document | Answers |
> |---|---|
> | **`ORBIT_CANONICAL_REFERENCE.md`** | **WHAT** — Institutional truth, master data, canonical rules, policy parameters, governance mandates |
> | **`ORBIT_SYSTEM_ARCHITECTURE.md`** | **HOW** — ORBIT technically connects, resolves, stores, and exposes those institutional relationships across modules |

---

## TABLE OF CONTENTS

1. [Architecture Principles](#1-architecture-principles)
2. [Eight-Layer Architecture Model](#2-eight-layer-architecture-model)
3. [Core Relational Model and Conceptual ERD](#3-core-relational-model-and-conceptual-erd)
4. [One Academic Identity Many Roles](#4-one-academic-identity-many-roles)
5. [Candidate Lifecycle](#5-candidate-lifecycle)
6. [Process Relationship Map](#6-process-relationship-map)
7. [Governance Relationship Map](#7-governance-relationship-map)
8. [Payment and Budget Relational Architecture](#8-payment-and-budget-relational-architecture)
9. [Role-Based Analytics Architecture](#9-role-based-analytics-architecture)
10. [Data Import and Staging Pipeline](#10-data-import-and-staging-pipeline)
11. [Canonical Services and Resolvers](#11-canonical-services-and-resolvers)
12. [Application Module Integration Map](#12-application-module-integration-map)
13. [Backward Compatibility Strategy](#13-backward-compatibility-strategy)
14. [Open Items Register](#14-open-items-register)
15. [Architecture Decision Log](#15-architecture-decision-log)
16. [Phase 2B Baseline Closure Record](#16-phase-2b-baseline-closure-record)

---

## 1. ARCHITECTURE PRINCIPLES

**P1 — Single Source of Truth**
Every data entity (Faculty, Programme, Academic, Candidate) has exactly ONE canonical record. All views, ViewModels, and resolvers derive their data from this single record.

**P2 — Derivation Over Duplication**
Derived relationships (Candidate → Faculty, Academic → PrimaryFaculty) are computed at runtime from the canonical registry chain. Never stored as independent copies.

**P3 — Role Is an Assignment, Not an Identity**
Dean, Programme Director, Supervisor, Assessor, Examiner, Reviewer — all are the same `Academic` entity holding an Assignment or Appointment record. One Academic may hold multiple roles.

**P4 — ID-Based Relationships**
All cross-entity relationships use canonical IDs as foreign keys (academicId, candidateId, programmeId, facultyId). Display names are NEVER used as relational keys.

**P5 — Doctoral-Only V1 Scope**
The Supervisor Workspace, PGR12-1, and PGR12-2 are strictly Level 6 (Doctoral). Master-level candidates (Level 5) are explicitly excluded from doctoral workflow queues.

**P6 — Effective-Dated Relationships**
All organisational assignments carry effectiveFrom, effectiveTo, and isActive to support point-in-time queries and future transitions.

**P7 — No Physical Database**
ORBIT V1 operates on in-memory canonical registries and mock fixtures. No SQL, ORM, Firebase, Supabase, or PostgreSQL migration without Level 1 Product Owner authorization.

**P8 — Business Logic Owns Invariants**
PGR12 stage-based locking, doctoral-only scope, and conflict routing (Supervisor=PD → Dean) are enforced at the ViewModel/service layer, not solely in the UI.

**P9 — Zero-Regression Guarantee**
All canonical integration is delivered with passing tests across the full test suite. No test shall be weakened or removed to achieve a green build.

---

## 2. EIGHT-LAYER ARCHITECTURE MODEL

```
Layer A: MASTER / REFERENCE
  Faculty, Programme, ProgrammeLevel, Subject, ProgrammeSubject,
  Academic, BudgetAccount, ResearchStageDefinition, ResearchRoadmapTemplate,
  SemesterEngine, ProgrammeCandidaturePolicy

Layer B: ORGANISATIONAL RELATIONSHIPS
  AcademicFacultyAffiliation, DeanAssignment, ProgrammeDirectorAssignment,
  PgcMembership, BudgetCoordinatorAssignment

Layer C: CANDIDATE / OPERATIONAL
  Candidate, CandidateStageHistory, SupervisionAppointment, ApplicationCase,
  ResearchAssessmentAttempt, PanelNomination, PanelAppointment, PaymentRecord

Layer D: WORKFLOW / PROCESS
  PGR01, PGR02, PGR03, PGR12-1, Proposal Defence, PGR11-1/2/3,
  PGR12-2, Viva Voce, PGR09, PGR09-1/2, Resubmission, Completion

Layer E: GOVERNANCE
  Programme Director Verification, Dean Conflict Resolution,
  PGC Consideration/Recommendation, MJPAU Approval, OUMGC Coordination

Layer F: FINANCE
  PaymentRecord lifecycle, Appointment Payability, OUMGC Processing,
  Budget Coordinator Endorsement, Finance Submission/Confirmation

Layer G: ANALYTICS
  Dean Scope, PD Scope, Budget Coordinator Scope, PGC Scope,
  OUMGC Institutional Scope

Layer H: DATA INTEGRATION
  Source Upload -> Raw Staging -> Validation -> Canonical ID Resolution
  -> Business Validation -> Exception Report -> Authorised Ingestion -> Audit
```

---

## 3. CORE RELATIONAL MODEL AND CONCEPTUAL ERD

> Conceptual ERD only — no database engine implied.

### 3.1 Master/Reference Entities

```
Faculty (1) ─── (M) Programme
  facultyId [PK]     programmeId [PK]
  canonicalCode      owningFacultyId [FK -> Faculty]
  costCentreCode     programmeLevelCode (5 or 6)

Programme (1) ─── (M) ProgrammeSubject
  programmeId [PK]   subjectId [FK -> Subject]

ResearchStageDefinition  [exactly 19]
  stageCode [PK: PRE-01 .. CMP-03]
  phaseName
  sequenceOrder
```

### 3.2 Academic and Organisational Entities

```
Academic (1) ─── (M) AcademicFacultyAffiliation
  academicId [PK]    affiliationId [PK]
                     academicId [FK]
                     facultyId  [FK -> Faculty]
                     affiliationType (PRIMARY/ADDITIONAL)
                     isActive

Academic (1) ─── (M) DeanAssignment            [-> Faculty]
Academic (1) ─── (M) ProgrammeDirectorAssignment [-> Programme]
Academic (1) ─── (M) PgcMembership
Academic (1) ─── (M) BudgetCoordinatorAssignment [-> Faculty]
```

### 3.3 Candidate and Supervision Entities

```
Candidate (1) ─── [DERIVED] ─── Programme ─── Faculty
  candidateId [PK]
  programmeId [FK -> Programme]
  owningFacultyId  DERIVED via ProgrammeRegistry (NOT stored)

Candidate (1) ─── (M) SupervisionAppointment
  candidateId [FK]   academicId [FK -> Academic]
                     role (MAIN/CO/LEAD-CO)
                     appointmentStatus
                     effectiveFrom / effectiveTo
                     isCrossFaculty
```

### 3.4 Workflow Entities

```
Candidate (1) ─── (M) ApplicationCase
  candidateId [FK]   applicationCaseId [PK]
                     applicationType (PGR12-1/PGR12-2)
                     stage [ApplicationStage]
                     waitingWith [WaitingWithParty]

ApplicationCase (1) ─── (M) ResearchAssessmentAttempt
  applicationCaseId [FK]   assessmentAttemptId [PK]
                            candidateId [FK]
                            assessmentType (PD/VIVA)
                            attemptNo (1, 2, 3...)
                            previousAttemptId [FK -> self, nullable]

ResearchAssessmentAttempt (1) ─── (M) PanelNomination
  assessmentAttemptId [FK]   nomineeName, institution, qualification
                              cvStatus (AVAILABLE/PENDING/UPLOADED)
                              nominationRoute (A/B)

PanelNomination (1) ─── (1) PanelAppointment  [after MJPAU approval]
  nominationId [FK]   panelRole (ASSESSOR/EXAMINER/REVIEWER/CHAIR)
                      appointmentStatus (PROPOSED -> ACCEPTED)

Candidate (1) ─── (M) CandidateStageHistory
  candidateId [FK]   stageCode [FK -> ResearchStageDefinition]
                     enteredAt / completedAt
```

### 3.5 Payment Chain

```
PaymentRecord
  paymentRecordId [PK]
  academicId      [FK -> Academic]
  appointmentId   [FK -> PanelAppointment | SupervisionAppointment]
  candidateId     [FK -> Candidate]
  programmeId     DERIVED via Candidate.programmeId
  facultyId       DERIVED via Programme.owningFacultyId
  budgetAccountId [FK -> BudgetAccount]
  policyReference [FK -> PaymentPolicyReference]
  honorariumAmount
  recordStatus    [PaymentRecordStatus]
```

---

## 4. ONE ACADEMIC IDENTITY MANY ROLES

| Role | Relationship Model | Key |
|---|---|---|
| Dean | DeanAssignment -> Faculty | facultyId |
| Programme Director | ProgrammeDirectorAssignment -> Programme | programmeId |
| PGC Member | PgcMembership -> Faculty scope | facultyId |
| Budget Coordinator | BudgetCoordinatorAssignment -> Faculty/Budget | facultyId |
| Supervisor | SupervisionAppointment (role=MAIN) -> Candidate | candidateId |
| Co-Supervisor | SupervisionAppointment (role=CO) -> Candidate | candidateId |
| Assessor | PanelAppointment (role=ASSESSOR) -> AssessmentAttempt | assessmentAttemptId |
| Examiner | PanelAppointment (role=EXAMINER) -> AssessmentAttempt | assessmentAttemptId |
| Reviewer | PanelAppointment (role=REVIEWER) -> AssessmentAttempt | assessmentAttemptId |
| Chairperson | PanelAppointment (role=CHAIR) -> AssessmentAttempt | assessmentAttemptId |

Resolution pattern:
```
Academic.academicId
  -> [RoleAssignment].academicId WHERE isActive = true
  -> [RoleAssignment].targetId (facultyId / programmeId / candidateId / assessmentAttemptId)
```

---

## 5. CANDIDATE LIFECYCLE

### 5.1 Faculty Derivation (Strictly Enforced)

```
Candidate.programmeId
  -> ProgrammeRegistry.getById(programmeId)
  -> Programme.owningFacultyId
  -> FacultyRegistry.getById(owningFacultyId)
```

NEVER store a separate Candidate.facultyId that can drift from this chain.

### 5.2 Doctoral vs Master Scope

```
programmeLevelCode == 6  ->  DOCTORAL  ->  Eligible for PGR12/Supervisor Workspace
programmeLevelCode == 5  ->  MASTER    ->  Excluded from doctoral workflow queues
```

**Key invariant:**
- Ahmad Razak, Chong Mei Ling, Kavitha Rajan, Siti Hajar Osman → Level 6 → appear in Prof. Hamzah's Doctoral Workspace.
- Grace Wong Ling (MN, Level 5, FAC-FTAS, Supervisor: Assoc. Prof. Dr. Faridah Yusof) → EXCLUDED from Prof. Hamzah's workspace.

### 5.3 Supervision Scope Resolution

```
Authenticated Supervisor.academicId
  -> SupervisionAppointmentRegistry.where(
       academicId == supervisor.academicId
       AND isActive == true
       AND candidate.programmeLevelCode == 6   // V1 doctoral scope
     )
  -> List<Candidate>  (authoritative doctoral roster)
```

### 5.4 Candidature Clock

| Programme Type | Coursework Sem | Research Sem | Normal Total |
|---|:---:|:---:|:---:|
| EDD, DBA, DN | 6 | 6 | 12 |
| PhD all streams | 1 | 12 | 13 |
| PhD by Research | 0 | 12 | 12 |
| Maximum for all | — | — | 24 |

Research Clock start = effective Supervisor Appointment semester.
GOT milestones are ADVISORY ONLY. Calendar passage does NOT mutate currentStageCode.

### 5.5 Research Stage Sequence (19 Canonical Stages)

```
PRE-01
  -> PRP-01 -> PRP-02 -> PRP-03
                  |           \--> PRP-04 (Pass/Correction)
                  |                  \--> PRP-R1 -> PRP-R2 -> PRP-R3 (Resubmission)
  -> THS-01 -> THS-02
  -> VVA-01 -> VVA-02
       \--> VVA-R1 -> VVA-R2 -> VVA-R3 (Resubmission)
  -> CMP-01 -> CMP-02 -> CMP-03
```

Repeated PD/Viva attempts: new ResearchAssessmentAttempt (attemptNo+1, previousAttemptId). Candidate record is never duplicated.

---

## 6. PROCESS RELATIONSHIP MAP

### 6.1 PGR12-1 / Proposal Defence

```
Candidate [PRP-02]
  -> Supervisor triggers PGR12-1 ApplicationCase
      -> Supervisor Readiness Report
          -> Assessor Nomination (Route A: OUM Directory | Route B: Open)
             CV: Available (A) | Uploaded (B)
             Status: PROPOSED | ACTION_REQUIRED | CV_PENDING
             NOT "Verified for PGC Tabling" until complete
          -> PGR12 Verification Routing:
             Supervisor.academicId != PD.academicId  -> Programme Director verifies
             Supervisor.academicId == PD.academicId  -> Faculty Dean verifies [CONFLICT]
          -> PGC Consideration / Recommendation
          -> MJPAU Formal Approval / Appointment
          -> Assessor Acceptance
          -> Reading Period
          -> [PRP-03] Proposal Defence AssessmentAttempt (attemptNo=1)
              -> PanelAppointment (ASSESSOR)
              -> PD Session Conducted
              -> PGR11-1, PGR11-2
              -> Outcome: PASS -> [PRP-04] Correction
                                    -> Reviewer Appointment (REVIEWER)
                                    -> PGR11-3
                                    -> Reviewer Approves -> [THS-01] Gate Cleared
                                    -> PAYMENT: Supervisor Ph1, Assessor, Reviewer
              -> Outcome: RESUBMISSION -> [PRP-R1..R3]
                                    -> New AssessmentAttempt (attemptNo=2)
```

### 6.2 PGR12-2 / Viva Voce

```
Candidate [THS-02]
  -> Supervisor triggers PGR12-2 ApplicationCase
      -> Supervisor Readiness Report
          -> Examiner Nomination: ZERO from Supervisor [STRICT]
          -> PGR12 Verification Routing (same conflict logic)
          -> Governance/OUMGC Appointment (no supervisor input on Examiners)
          -> Examiner Appointment + Acceptance
          -> Reading Period
          -> [VVA-01] Viva AssessmentAttempt (attemptNo=1)
              -> PanelAppointment (EXAMINER, CHAIR)
              -> Viva Session Conducted
              -> PGR09, PGR09-1
              -> Outcome: ACCEPT -> [VVA-02] Correction
                                    -> Reviewer Appointment
                                    -> PGR09-2
                                    -> Reviewer Approves -> [CMP-01] Gate Cleared
                                    -> PAYMENT: Supervisor Ph2, Examiner, Reviewer
              -> Outcome: RESUBMISSION -> [VVA-R1..R3]
                                    -> New AssessmentAttempt (attemptNo=2)
          -> [CMP-02] -> [CMP-03] Final Completion
```

### 6.3 PGR12 Stage-Based Locking (ViewModel Enforced)

| Stage | Supervisor Edit |
|---|:---:|
| draft | YES |
| returnedForAction | YES |
| returnedForAmendment | YES |
| facultyReview | NO |
| oumgcVerification | NO |
| readyForPgc | NO |
| submittedToPgc | NO |
| pgcConsideration | NO |
| mjpauApproved | NO |
| Any later governance state | NO |

Enforcement: ApplicationsViewModel.endorseSupervisorReadiness() checks stage BEFORE mutating.

### 6.4 Nomination Completeness

Nominee reaches "Verified for PGC Tabling" ONLY when ALL satisfied:
- Name: present
- Institution: present
- Qualification: present
- CV: Available or Uploaded
- Lifecycle stage permits tabling

Prior statuses: PROPOSED -> ACTION_REQUIRED -> CV_PENDING
NEVER hardcode verifiedForTabling = true in fixture data.

---

## 7. GOVERNANCE RELATIONSHIP MAP

```
PGC (Postgraduate Committee)
  Members: Academic -> PgcMembership -> Faculty scope
  Function: CONSIDERS and RECOMMENDS (does NOT formally approve)
  Scope:    Faculty-level cases with stage in [readyForPgc, submittedToPgc, pgcConsideration]

MJPAU
  Function: FORMALLY APPROVES and APPOINTS
  Authority: Supervisor appointments, Panel appointments

OUMGC (OUM Graduate Centre)
  Function: ADMINISTERS and COORDINATES graduate processes
  Scope:    Institution-wide (all Faculties, all Programmes)

Faculty Dean
  Assignment: Academic -> DeanAssignment -> Faculty (effective-dated)
  PGR12 role: Verifies when Supervisor == ProgrammeDirector (conflict override)
  Scope:      Faculty -> All Programmes -> All Candidates

Programme Director
  Assignment: Academic -> ProgrammeDirectorAssignment -> Programme (effective-dated)
  PGR12 role: Standard verifier when Supervisor != ProgrammeDirector
  Scope:      Programme -> Candidates in that Programme
```

---

## 8. PAYMENT AND BUDGET RELATIONAL ARCHITECTURE

### 8.1 Payment Lifecycle

```
Appointment [MJPAU Approved]
  -> PaymentRecord.status = appointmentRegistered
      -> Academic Accepts Appointment
          -> PaymentRecord.status = eligibilityInitiated
              -> Role Completion Trigger:
                  Supervisor Ph1:  Post-PD Correction approved by Reviewer
                  Supervisor Ph2:  Post-Viva Correction approved by Reviewer
                  Assessor:        PD Session Conducted
                  Examiner:        Viva Session Conducted
                  Reviewer:        Relevant Correction Approved
                  -> PaymentRecord.status = readyForProcessing
                      -> OUMGC Processing
                          -> Budget Coordinator Endorses
                              -> Director OUMGC Approves
                                  -> Submitted to Finance
                                      -> Finance Confirms -> PAID
```

### 8.2 Honoraria Rates & Canonical Payment Classification

Canonical payment treatment is derived from entitlement policy, separate from institutional relationship:

| Role / Category | Payment Treatment | Rate | Trigger | Note |
|---|---|:---:|---|---|
| Supervisor Phase 1 | Direct Honorarium | RM 2,000 (Full) / RM 1,000 (Shared) | Post-PD correction approved | Main SV Full; Ordinary Co-SV Shared |
| Supervisor Phase 2 | Direct Honorarium | RM 5,500 (Full) / RM 2,750 (Shared) | Post-Viva correction approved | Main SV Full; Ordinary Co-SV Shared |
| External PD Assessor | Direct Honorarium | RM 300 | PD Session Conducted | Bank onboarding required |
| External Viva Examiner | Direct Honorarium | RM 700 | Viva Session Conducted | Bank onboarding required |
| **Regular Internal OUM Reviewer** | `SALARIED_INTERNAL` | **RM 0** | Ordinary duty | Employment duty; no additional honorarium |
| **Adjunct Professor Reviewer** | `DIRECT_HONORARIUM` | **RM 150** | Requires PO confirmation | Internal/Adjunct holding direct honorarium exception |
| **External Academic Reviewer** | `DIRECT_HONORARIUM` | **RM 150** | Requires PO confirmation | Direct honorarium; bank onboarding required |
| **Unqualified Reviewer** | Ineligible | **RM 0** | N/A | Missing appointment or not assessor/examiner |

### 8.3 Budget Resolution Chain

```
PaymentRecord -> Candidate.programmeId
  -> ProgrammeRegistry -> Programme.owningFacultyId
  -> FacultyRegistry -> Faculty.costCentreCode
  -> BudgetCoordinatorAssignment (for that Faculty)
  Budget Code: "611004" (universal)
```

| Faculty | Cost Centre | Budget Code |
|---|:---:|:---:|
| FAC-FBM | "5410" | "611004" |
| FAC-FSSH | "5420" | "611004" |
| FAC-FoE | "5430" | "611004" |
| FAC-FTAS | "5440" | "611004" |
| FAC-FCA | "5450" | "611004" |

### 8.4 Reviewer Payment Classification & Completion Trigger

Reviewer RM150 entitlement applies ONLY when all canonical conditions are satisfied:
1. Academic holds a formal Reviewer appointment on the AssessmentAttempt.
2. Academic served as the relevant External Assessor (PD) or External Examiner (Viva) on the same AssessmentAttempt where required by approved policy.
3. Academic holds a payable entitlement category:
   - **Regular Internal OUM Academic:** Salaried employee -> **RM0** additional ORBIT honorarium.
   - **Adjunct Professor:** Institutional relationship may be Internal OUM / Adjunct, but holds a **direct-honorarium exception** -> **RM150** when eligible. Bank onboarding required.
   - **External Academic:** Direct honorarium -> **RM150** when eligible. Bank onboarding required.
4. **Unqualified Reviewer Appointment:** Missing formal appointment or did not serve as External Assessor/Examiner on same attempt -> **RM0** (no payable entitlement).

Do NOT implement `institutionalRelationship == internal -> RM0`. Payment treatment derives strictly from the canonical payment classification policy.

> [!IMPORTANT]
> **REVIEWER PAYMENT COMPLETION TRIGGER = REQUIRES PRODUCT OWNER CONFIRMATION**
> The exact operational completion trigger (e.g. whether payable upon Reviewer correction approval, OUMGC correction verification, or another formal governance sign-off) is NOT canonically locked and remains under policy confirmation. Do NOT canonically lock "payable upon OUMGC correction verification" or any equivalent completion trigger yet. Validated eligibility conditions are preserved separately from the payment completion trigger.

Do not generalise Reviewer payability to arbitrary external panel members.

---

## 9. ROLE-BASED ANALYTICS ARCHITECTURE

Query patterns are relationship-ready in Phase 2B. Dashboards are not yet implemented.

### 9.1 Faculty Dean Scope

```
Academic (Dean) -> DeanAssignment -> facultyId
  -> ProgrammeRegistry.where(owningFacultyId == facultyId)
  -> CandidateRegistry.where(programmeId IN programmes)
  -> ApplicationCases for those Candidates
  -> PaymentRecords for those Candidates
```

### 9.2 Programme Director Scope

```
Academic (PD) -> ProgrammeDirectorAssignment -> programmeId
  -> CandidateRegistry.where(programmeId == programmeId)
  -> ApplicationCases for those Candidates
  -> PGR12-1 cases awaiting PD verification
```

### 9.3 Budget Coordinator Scope

```
Academic (BC) -> BudgetCoordinatorAssignment -> facultyId, costCentreCode
  -> PaymentRecords where Faculty matches
  -> Grouped by semester, role, Academic
```

### 9.4 PGC Scope

```
Academic (PGC) -> PgcMembership -> Faculty scope
  -> ApplicationCases with stage IN [readyForPgc, submittedToPgc, pgcConsideration]
```

### 9.5 OUMGC Institutional Scope

```
All Candidates (no Faculty filter)
  -> All ApplicationCases
  -> All PaymentRecords with status IN [oumgcProcessing .. paid]
```

---

## 10. DATA IMPORT AND STAGING PIPELINE

```
Stage 1: SOURCE UPLOAD
  Authorised administrator uploads Excel/CSV source file.

Stage 2: RAW STAGING
  File stored as-is with upload metadata (uploader, timestamp, hash).

Stage 3: SCHEMA VALIDATION
  Column presence, data types, mandatory field checks.

Stage 4: CANONICAL ID RESOLUTION
  Map raw codes to canonical IDs:
  Faculty code -> facultyId, Programme code -> programmeId,
  Staff number -> academicId, Student ID -> candidateId.

Stage 5: BUSINESS-INVARIANT VALIDATION
  Programme -> Faculty integrity, Level enforcement,
  Supervision capacity rules, Stage sequence validity.

Stage 6: EXCEPTION REPORT
  Any failed rows reported with reason code; human review required.

Stage 7: AUTHORISED INGESTION
  Product Owner / Data Custodian formally authorises merge.

Stage 8: AUDIT HISTORY
  Immutable record: who uploaded, when, what changed,
  previous value, new value, authorising party.
```

INVARIANT: Raw staged data NEVER directly overwrites canonical registry data. Ingestion only occurs after Stages 3-6 pass and Stage 7 authorisation is granted.

---

## 11. CANONICAL SERVICES AND RESOLVERS

### 11.1 Existing (Phase 2A — lib/canonical/)

| File | Purpose |
|---|---|
| registries/faculty_registry.dart | 5 canonical Faculties |
| registries/programme_registry.dart | 34 canonical Programmes |
| registries/programme_level_registry.dart | Level 5/6 definitions |
| registries/academic_registry.dart | Academic personas + affiliations |
| registries/organisational_assignment_resolver.dart | Dean, PD, BC, PGC + PGR12 router |
| registries/research_stage_registry.dart | 19 canonical Research Stages |
| registries/candidature_policy_registry.dart | PhD/DBA/EDD/DN candidature rules |
| registries/payment_policy_registry.dart | Honoraria rates + triggers |
| registries/subject_registry.dart | Programme subjects |
| engine/semester_engine.dart | Semester code arithmetic |

### 11.2 Phase 2B Services (New — lib/canonical/services/)

| File | Purpose |
|---|---|
| services/supervision_resolver.dart | Supervision lookups: roster, capacity, Grace exclusion, doctoral scope |
| services/workflow_relationship_resolver.dart | ApplicationCase, AssessmentAttempt, PanelAppointment, locking guard |
| services/analytics_scope_resolver.dart | Dean/PD/BC/PGC/OUMGC query scope resolution |

### 11.3 Key Resolver APIs

**SupervisionResolver**
- getActiveDoctoraSupervisees(supervisorAcademicId) -> List<SupervisionAppointment>
- getSupervisorCapacity(supervisorAcademicId) -> SupervisionCapacityResult
- isSuperviseeOf(supervisorAcademicId, candidateId) -> bool
- resolveMainSupervisorId(candidateId) -> String?

**WorkflowRelationshipResolver**
- getApplicationCasesForSupervisor(supervisorAcademicId) -> List<ApplicationCase>
- getAssessmentAttemptsForCandidate(candidateId) -> List<ResearchAssessmentAttempt>
- getPanelAppointmentsForAttempt(assessmentAttemptId) -> List<PanelAppointment>
- canSupervisorEditCase(applicationCase) -> bool
- resolveVerifierForCase(applicationCase) -> String (academicId)

**AnalyticsScopeResolver**
- getDeanScope(deanAcademicId) -> DeanAnalyticsScope
- getProgrammeDirectorScope(pdAcademicId) -> PdAnalyticsScope
- getBudgetCoordinatorScope(bcAcademicId) -> BudgetAnalyticsScope
- getPgcScope(pgcAcademicId) -> PgcAnalyticsScope
- getOumgcInstitutionalScope() -> InstitutionalAnalyticsScope

---

## 12. APPLICATION MODULE INTEGRATION MAP

### Supervisor Workspace

| | |
|---|---|
| Current Data Source | SuperviseeModel list in supervisee_models.dart (mock fixture) |
| Canonical Target | SupervisionResolver.getActiveDoctoraSupervisees(supervisorId) |
| Resolver | SupervisionResolver -> AcademicRegistry -> SupervisionAppointmentRegistry |
| Phase 2B Status | Compatibility adapter wraps mock data with canonical doctoral scope filter |
| Technical Debt | Mock SuperviseeModel to be replaced by canonical Candidate + SupervisionAppointment in Phase 3 |

### PGR12-1 Form

| | |
|---|---|
| Current Data Source | ApplicationCase with inline nomination data |
| Canonical Target | ApplicationCase -> ResearchAssessmentAttempt -> PanelNomination |
| Resolver | WorkflowRelationshipResolver.getApplicationCasesForSupervisor() |
| Phase 2B Status | Stage locking guard added to ViewModel; nomination completeness derived |
| Technical Debt | verifiedForTabling hardcodes to be eliminated |

### PGR12-2 Form

| | |
|---|---|
| Current Data Source | ApplicationCase (viva type) |
| Canonical Target | ApplicationCase -> ResearchAssessmentAttempt (Viva type) |
| Phase 2B Status | Zero-examiner-nomination invariant preserved |
| Technical Debt | Panel appointment / nomination split |

### Academic Profile

| | |
|---|---|
| Current Data Source | AcademicProfileModel (mock fixture) |
| Canonical Target | AcademicRegistry.getById() + AcademicRegistry.getPrimaryFacultyId() |
| Phase 2B Status | Prof. Hamzah persona wired; Faculty derived canonically |
| Technical Debt | Full Academic list migration when DSR-01 resolved |

### Assessor Workspace

| | |
|---|---|
| Current Data Source | Mock assessment fixtures |
| Canonical Target | PanelAppointment (ASSESSOR) -> ResearchAssessmentAttempt -> Candidate |
| Phase 2B Status | Resolver interfaces defined; full wiring Phase 3 |

### Examiner Workspace

| | |
|---|---|
| Current Data Source | Mock examiner fixtures |
| Canonical Target | PanelAppointment (EXAMINER) -> ResearchAssessmentAttempt -> Candidate |
| Phase 2B Status | Resolver interfaces defined; full wiring Phase 3 |

### Applications Management (OUMGC View)

| | |
|---|---|
| Current Data Source | MockApplicationsData.initialApplications |
| Canonical Target | ApplicationCase list via AnalyticsScopeResolver.getOumgcInstitutionalScope() |
| Phase 2B Status | Faculty/Programme filters to use canonical codes |

### Governance / PGC View

| | |
|---|---|
| Current Data Source | ApplicationCase list filtered by stage |
| Canonical Target | AnalyticsScopeResolver.getPgcScope() |
| Phase 2B Status | Resolver defined; view wiring Phase 3 |

### Payment / Honorarium

| | |
|---|---|
| Current Data Source | Payment data embedded in ApplicationCase mock |
| Canonical Target | PaymentRecord -> Appointment -> Candidate -> Programme -> Faculty -> BudgetAccount |
| Phase 2B Status | Payment chain model defined; UI wiring Phase 3 |

### Candidate Detail / 360 View

| | |
|---|---|
| Current Data Source | AdminCandidate360View with mock candidate data |
| Canonical Target | Candidate -> ProgrammeRegistry -> FacultyRegistry |
| Phase 2B Status | Faculty derivation via canonical chain |

---

## 13. BACKWARD COMPATIBILITY STRATEGY

### Compatibility Adapter Pattern

```
UI / ViewModel
    |
    v
[CompatibilityAdapter]
    |-- Queries canonical resolver
    |-- Falls back to mock fixture if canonical data absent
    +-- Enforces canonical invariants (doctoral scope, capacity, locking)
```

Adapters are transitional. Removed in Phase 3 when mock fixtures are replaced.

### Phase-Gated Migration

| Phase | Focus |
|---|---|
| Phase 2A | Canonical models, registries, engine — no UI touch |
| Phase 2B | Resolvers/services + ViewModel guards + architectural wiring |
| Phase 3 | Candidate data migration from doctoral_master_database |
| Phase 4 | UI refactoring to canonical data sources |
| Phase 5 | Analytics dashboards using canonical scope resolvers |

### Invariants at Every Phase

- All Phase 2A tests pass (31/31).
- Grace Wong excluded from Prof. Hamzah's doctoral workspace.
- Prof. Hamzah capacity: 4 active / 50 max / 46 available.
- PGR12 locking enforced at ViewModel layer (not UI only).
- 19 canonical Research Stages — no additions, no removals.
- No hardcoded verifiedForTabling = true in nomination fixtures.

---

## 14. OPEN ITEMS REGISTER

| ID | Item | Status |
|---|---|---|
| DSR-01 | External Academician Master Dataset | DATA SOURCE REQUIRED |
| DSR-LEARNING-CENTRE | Learning Centre Master (if canonical integration needed) | DATA SOURCE REQUIRED |
| PCR-CROSS-FACULTY | Cross-Faculty Supervision Governance Approval Route (exact routing) | POLICY CONFIRMATION REQUIRED |
| PCR-REVIEWER-TRIGGER | Reviewer Payment Completion Trigger (exact milestone trigger) | REQUIRES PRODUCT OWNER CONFIRMATION |

Do NOT implement PCR-CROSS-FACULTY routing logic until the Product Owner explicitly resolves this policy. The isCrossFaculty metadata field exists on SupervisionAppointment for future use.
Do NOT canonically lock the Reviewer payment completion trigger until Product Owner confirmation is formally issued.

---

## 15. ARCHITECTURE DECISION LOG

| ADL-ID | Decision | Rationale | Date |
|---|---|---|---|
| ADL-01 | Faculty count fixed at 5 | Product Owner audit closure; FBSS/FEH/FAMS excluded | Sep 2026 |
| ADL-02 | FCA = Faculty of Computing & Analytics only | "Faculty of Communication & Arts" is non-authoritative legacy | Sep 2026 |
| ADL-03 | Nursing (MN, DN) -> FAC-FTAS | Product Owner PCR-02 closure; no health sciences faculty | Sep 2026 |
| ADL-04 | MEd preserved as canonical code | Product Owner confirmed MEd casing against FSSH | Sep 2026 |
| ADL-05 | 19 Research Stages exact and locked | ORBIT Research Stage Canonical Reference v1 | Sep 2026 |
| ADL-06 | No physical database in V1 | Product Owner architectural constraint | Sep 2026 |
| ADL-07 | PGR12-2: zero Supervisor Examiner nominations | OUM governance policy; Examiners appointed centrally | Sep 2026 |
| ADL-08 | Reviewer RM150 payable to external panel members only | Internal academics are SALARIED_INTERNAL | Sep 2026 |
| ADL-09 | GOT milestones advisory; cannot mutate currentStageCode | Separation of advisory planning from operational lifecycle | Sep 2026 |
| ADL-10 | PGR12 locking enforced at ViewModel layer | Business logic must not reside solely in UI | Sep 2026 |
| ADL-11 | Doctoral-only V1 scope for PGR12/Supervisor Workspace | V1 scope decision; Master candidates excluded | Sep 2026 |
| ADL-12 | Candidate Faculty strictly derived via Programme chain | Prevents dual-maintenance divergence | Sep 2026 |
| ADL-13 | OUMGC = Graduate Centre (not CGS) | Product Owner canonical naming confirmation | Sep 2026 |
| ADL-14 | Supervisor capacity: Prof=50, AProf=45, SL=40, Lect=20 | Replaces legacy numeric maxima (7/5/4/3) | Sep 2026 |
| ADL-15 | Phase 2B uses resolvers alongside mock data (adapters) | Zero-regression delivery; mock replacement in Phase 3 | Sep 2026 |

---

## 16. PHASE 2B BASELINE CLOSURE RECORD

**Formal Closure Status:** APPROVED AND CLOSED BY PRODUCT OWNER  
**Closure Date:** 27 September 2026  
**Architectural Baseline State:** LOCKED (Do not reopen or redesign without formal PO policy change)

### 16.1 Accepted Canonical Architecture Components
The following 14 canonical architecture components constitute the locked Phase 2B baseline:
1. **Canonical Reference Centre** (`local_reference/reference_centre/`)
2. **Faculty Registry** (`FacultyRegistry` — 5 active faculties)
3. **Programme Registry** (`ProgrammeRegistry` — 34 programmes, 11 doctoral, 23 master/pgdip)
4. **Academic Registry** (`AcademicRegistry` — unified academic personas, single identity)
5. **Organisational Assignment Resolver** (`OrganisationalAssignmentResolver` — Deans, PDs, BCs, PGC)
6. **Subject Registry** (`SubjectRegistry` — research courses and subjects)
7. **Research Stage Registry** (`ResearchStageRegistry` — exactly 19 canonical research stages)
8. **Candidature Policy Registry** (`CandidaturePolicyRegistry` — candidature and research semester limits)
9. **Payment Policy Registry** (`PaymentPolicyRegistry` — honoraria rates, eligibility rules, and triggers)
10. **Semester Engine** (`SemesterEngine` — 3 semesters/year, sequential math)
11. **Supervision Resolver** (`SupervisionResolver` — appointment, roles, capacity tracking)
12. **Workflow Relationship Resolver** (`WorkflowRelationshipResolver` — stage-to-form mappings, permissions)
13. **Analytics Scope Resolver** (`AnalyticsScopeResolver` — role-based organizational filters)
14. **Canonical Compatibility Adapter** (`CanonicalCompatibilityAdapter` — bridge layer preserving zero regressions)

### 16.2 Accepted Canonical Relationship Model
- **Candidate Derivation Chain:**
  `Candidate` → `Programme` → `Owning Faculty` → `Programme Director` → `Faculty Dean`
- **Academic Persona & Appointment Chain:**
  `Academic` → `Institutional Relationship` → `Academic Category` → `Faculty Association` → `Programme Eligibility` → `Appointment Role` → `Payment Treatment`
- **Supervision & Governance Flow:**
  `Candidate` → `Supervisor Appointment` → `Research Stage` → `Application / Workflow` → `Governance Route` → `Assessment Attempt` → `Panel Appointment` → `Correction / Verification` → `Payment Entitlement`

### 16.3 Accepted Supervisor Workflow & Stage Invariants
- **Editable Stages for Supervisor:** `draft`, `returnedForAction`, `returnedForAmendment`
- **Locked / Read-Only Stages:** All post-supervisor governance stages (`submittedToFaculty`, `facultyReview`, `readyForPgc`, `submittedToPgc`, `pgcConsideration`, etc.) are locked against supervisor mutation.
- **Single Authoritative State:** Legacy `supervisorVerification` compatibility remains strictly isolated through the `CanonicalCompatibilityAdapter` and does not compete with canonical stage governance.

### 16.4 Accepted Payment & Reviewer Eligibility Classification
- **Regular Internal OUM Academic:** `salariedInternal` → RM0 additional honorarium (employment duty).
- **Adjunct Professor:** `internal` (Internal OUM / Adjunct) → `directHonorarium` exception → RM150 when attempt conditions are met. (Adjuncts are NOT reclassified as External).
- **External Academic:** `external` → `directHonorarium` → RM150 when attempt conditions are met.
- **Reviewer RM150 Eligibility Conditions (Requires ALL):**
  1. Active formal Reviewer appointment on the relevant `AssessmentAttempt`.
  2. Prior appointed Assessor or Examiner service on the **SAME** assessment attempt.
  3. `PaymentTreatment.directHonorarium`.
- **Reviewer Payment Completion Trigger:**
  `PCR-REVIEWER-TRIGGER`: Reviewer Payment Completion Trigger  
  Status: **REQUIRES PRODUCT OWNER CONFIRMATION** (Must NOT be invented or inferred).

### 16.5 Accepted Master Data Integrity
- Exactly 5 active OUM faculties (`FAC-FBM`, `FAC-FSSH`, `FAC-FoE`, `FAC-FTAS`, `FAC-FCA`).
- Master of Nursing (`PRG-MN`) and Doctor of Nursing (`PRG-DN`) belong strictly to `FAC-FTAS`.
- Doctoral-Only V1 Supervisor Workspace / PGR12 scope: Level 6 doctoral candidates only.
- Grace Wong Ling (`APP-2026-0104`) is retained as genuine Level 5 Master candidate and excluded from doctoral queues.
- Siti Sarah (`APP-2026-0103`) is retained as Doctor of Philosophy (Education), `FAC-FoE`, `readyForPgc`, read-only locked.
- Canonical Academic IDs: `ACAD-HARVINDER-KAUR` (Harvinder Kaur a/p Dharam Singh, PD PhD Edu) and `ACAD-MAHANI-MALIK` (Mahani binti Abdul Malik, Dean FoE). No shortened aliases.

### 16.6 Phase 2B Verification Baseline
- **Canonical Phase 2B System Architecture Tests:** 30 / 30 PASS
- **Canonical Phase 2A Foundation Tests:** 31 / 31 PASS
- **Applications ViewModel Tests:** 24 / 24 PASS
- **Wave 2 Supervisor / PD Tests:** 64 / 64 PASS
- **Wave 3 My Profile / Onboarding Tests:** 15 / 15 PASS
- **Full Repository Test Suite:** 640 / 640 PASS (100%)
- **Regressions:** *No regressions detected by the executed automated test suites.*
- **Static Analysis (`lib/canonical`):** 0 issues
- **Static Analysis (Full Repository):** 0 errors, 0 warnings (39 pre-existing info-level legacy UI deprecation notices).

### 16.7 Prominently Preserved Open Items
- **`PCR-REVIEWER-TRIGGER`:** Reviewer Payment Completion Trigger — **REQUIRES PRODUCT OWNER CONFIRMATION**
- **`PCR-CROSS-FACULTY`:** Cross-Faculty Supervision Governance Approval Route — **POLICY CONFIRMATION REQUIRED**

---

*End of ORBIT System Architecture Document — Phase 2B Baseline (Closed)*

