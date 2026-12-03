# ORBIT — Antigravity Operating Brief

**Decision cut-off:** 3 October 2026, 18:09 Malaysia time.  
**Product Owner:** Sazrin Bin Mohd Mohtar, Manager, OUM Graduate Centre.  
**Purpose:** Preserve the approved product architecture and business decisions, stop fixture-driven policy invention, and finish the current correction batch through a bounded evidence-based workflow.

## 1. Instructions for Antigravity

Read this document in full during this onboarding. At later task starts, reload the authority/operating boundaries, latest decision changes and sections relevant to that task. It consolidates approved instructions and source evidence; it is not authority to rebuild ORBIT, import live records, migrate browser data, or implement every feature described here.

You are the implementation agent. The Product Owner determines business policy, institutional authority, process ownership and acceptance. Choose routine technical details yourself within those decisions. Do not invent a business decision to remove a coding obstacle.

### First execution

1. Inspect the current working tree and existing project instruction files, architecture documents, accepted business rules, source manifests and the current task's logs. Preserve all existing uncommitted work.
2. Retain this brief in the project's existing controlled documentation area. Reuse an existing decision ledger where one exists. Add a concise pointer from the project's **actually supported and loaded instruction mechanism**. Inspect that mechanism rather than guessing a configuration path. Preserve unrelated instructions and security/approval controls.
3. Record where the brief is retained, which instruction mechanism loads it, and how a later task will find it. Do not claim it is “embedded” merely because it appeared once in chat. If automatic loading cannot be verified, say so and identify the explicit file-read instruction needed at task start.
4. Reconcile the known source references below with files actually present in the project. Record missing source files and existing equivalents once. Do not pretend to have read unavailable files or create substitute source evidence.
5. Continue the **already-authorized regression closure**: investigate the ten failures reported in the full suite and the faculty mapping conflict. If the running task has already resolved them, inspect its results instead of restarting it. Do not create a second competing repair stream.
6. Stop after the current task's acceptance conditions are met. Report unrelated findings once in the existing backlog. Do not start Phase 3 Batch 2 or a platform-wide refactor.

This sequence authorizes documentation alignment and continuation of existing authorized repairs. A missing policy blocks only the dependent business action; it does not block unrelated read-only tracing or already-approved fixes.

## 2. Authority, evidence and decision precedence

| Priority | Source | Permitted use |
|---|---|---|
| 1 | Latest explicit Product Owner decision within its stated scope | Controls the product requirement. A UAT fixture decision is not an institutional approval event. |
| 2 | Approved OUM policy, controlled procedure, committee decision and verified source records | Establishes policy and recorded facts for the relevant date, person, programme and case. |
| 3 | Accepted architecture, protected milestones and earlier approved decisions | Remains valid unless explicitly superseded. |
| 4 | Supplied database snapshots and source documents | Evidence for their actual fields and time period; assess blanks, errors, conflicting versions and provenance. |
| 5 | Current code, configuration, mock fixtures and tests | Implementation evidence. A class or file named “canonical” does not establish institutional truth. |
| 6 | Agent reports, assumptions and generated examples | Claims or proposals requiring evidence; never a replacement for policy or approval. |

Apply supersession narrowly. Record what changed and what remains valid. A newer agent report does not supersede a PO decision. A database's factual faculty mapping outranks an unsupported prototype label. If approved institutional evidence conflicts with a PO statement presented as a factual claim, surface the specific conflict rather than inventing a reconciliation.

Use these evidence labels: **PO-approved rule; source-record fact; PO-approved UAT fixture; implementation verified; browser observed; reported but unverified; unresolved; deferred**. Do not promote one category into another without new evidence.

Preserve these distinctions:

- relationship confirmed ≠ appointment approved ≠ appointment accepted;
- academic profile present ≠ active PD appointment;
- nominee ≠ selected panel member ≠ approved appointee;
- report draft ≠ submitted report ≠ current-cycle submitted report;
- academic task completed ≠ payment-ready ≠ paid;
- sample preview ≠ issued letter ≠ signed/downloadable PDF;
- HTTP 200 ≠ current code served ≠ browser UAT passed;
- test passes ≠ institutional policy confirmed.

## 3. Why the recent correction loop occurred—and the replacement method

These patterns are evidenced by the supplied Antigravity reports and screenshots. They are not a claim about every model or the Antigravity product generally.

| Observed pattern | Required replacement |
|---|---|
| Copying Hamzah's profile/counts/letters into another persona | Resolve one academic identity and its own records; never inherit another person's facts as fallback. |
| Adding `isDavid` and similar branches to fix a visible symptom | Trace the shared relationship query and its consumers. Repair the common binding where appropriate without broad redesign. |
| First-name substring authorization | Resolve explicit known aliases to a stable academic ID; require exact appointment ownership. Ambiguous or conflicting identity inputs fail closed. |
| Assigning Accepted, then MJPAU Approved, to make a roster query succeed | Keep relationship, approval evidence and acceptance separate. Unknown evidence stays unknown. |
| Calling a copied historical total verified or self-declared | Preserve provenance. A template copy is neither verified history nor the academic's declaration. |
| Confusing Faridah Hassan with Faridah Yusof | Check full identity and stable IDs before editing or testing. |
| Testing one widget/persona while the browser uses another route | Verify the actual entry point, selected identity and shared implementation for each affected route. |
| Reporting milestone numbers from interleaved logs as suite totals | Use completed per-suite output or machine-readable results. Never infer totals from test titles. |
| Calling failing tests legacy without evidence | Classify every failure against a rule and change; retain meaningful assertions. |
| Treating a long success report as closure | Deliver compact evidence: changed behavior, tests, actual browser observation, remaining limitation. |

For each bounded repair, maintain one short trace:

**PO/source requirement → identity and record keys → shared resolver/state transition → affected screens/documents → focused verification → actual runtime evidence.**

Do not patch downstream screens independently while leaving their upstream data relationship inconsistent. Do not add fields, statuses or fixtures solely to satisfy a test. If the same repair fails again, revisit the trace before adding another exception.

## 4. Product architecture that remains fixed

**ORBIT is one integrated postgraduate research-lifecycle platform for OUMGC.** The accepted foundations are one shared case/state model, one authoritative destination per business purpose, role-based progressive disclosure and domain-enforced workflow gates.

- V1 is doctoral-only, using the governed doctoral level. Master's workflows are V2. Keep source Master's records intact but exclude them from V1 doctoral workspaces, counts, documents and decision queues.
- Academic profiles, programme/faculty registries, candidate records and appointments are shared across roles. A role switch changes the authorized view; it must not rewrite the subject, recipient, faculty, record ownership or case state.
- Manager screens provide oversight, exceptions, workload and links to operational destinations. Do not duplicate every operational module.
- Operational UI is English. Formal PGC/MJPAU papers and committee records are Bahasa Melayu.
- Current state advances through valid transitions; earlier decisions and evidence remain in history.
- Domain/retrieval/action-layer authorization is mandatory as well as UI filtering. Hiding a button alone does not protect an action.
- V1 uses controlled internal datasets/uploads/manual imports. Production HR, ICEMS/Oracle, Finance and Examination integrations remain deferred. Preserve integration-ready interfaces without claiming that mock/localStorage behavior is a production backend.
- Preserve protected accepted milestones. Their existence does not authorize Git operations in this session.

### Logical relationships—not an instruction for a schema rewrite

| Record | Required relationship and separation |
|---|---|
| Academic | One identity; affiliations, rank, category and expertise belong to that identity. Role/PD assignments are separate records. |
| Candidate / candidature | Stable person/candidate identity linked to a programme/candidature. Staff status is a candidate attribute, not automatic Dean authority. |
| Programme / faculty | Canonical programme links to the appropriate faculty. An academic's personal faculty and a candidate's programme faculty are different facts. |
| PD assignment | Academic + programme + active assignment. Faculty membership or a role-selector caption alone grants no authority. |
| Supervisory appointment | Academic + candidature/candidate + Main/Co role + lifecycle/status/evidence. Do not recreate it for every examination resubmission. |
| Application | Candidate/candidature + application type + internal application ID + displayed reference. These identifiers are not interchangeable. |
| Submission cycle / version | Belongs to an application. Previous reports and documents remain associated with their original cycle. |
| Governance record | Case + faculty + committee/cycle/meeting + decision + conditions + actor/time/evidence. Meeting numbering and examination resubmission versions are separate. |
| Panel nomination / appointment | Academic + case/session/cycle + Assessor/Examiner/Chair/Reviewer role. Preserve nomination, selection, approval and acceptance separately. |
| Report | Exact case/cycle and author/role; draft/submission/version/date where recorded. |
| Correction round | Session/outcome + amended document + candidate response + supervisor verification + appointed reviewer decision. |
| Document | Exact owning appointment/case/cycle as appropriate, recipient/role, recorded version and issuance status. A letter's recipient does not follow the viewer. |
| Claim / payment | Immutable claim ID linked to the correct payable appointment/candidature and role-specific milestones. |
| Audit and handoff | Formal decision produces one handoff and dependent tasks; retries must not duplicate effects. |

A dossier, roster, count, badge, calendar entry and letter must resolve the same underlying relationships. If a covered authoritative source returns zero active records, zero is valid. Do not resurrect a static count. Source unavailable and source available with zero are different states.

## 5. Approved process chain and responsibilities

The following describes the approved process dependencies, not permission to implement deferred functionality now. Use the existing accepted transition model and source forms; do not invent outcome routes where the sources leave a question unresolved.

| Process | Owner/action | Evidence and downstream effect |
|---|---|---|
| PGR01 nomination | Candidate supplies nomination and required supporting material; nominated supervisor provides required consent/signature | Enables the appropriate programme/OUMGC/governance review; a nomination signature is not automatically the later appointment acceptance. |
| PGR02 change | Candidate initiates the supervisor-change request through the established workflow | Preserve the original appointment and decision history; apply an actual approved change rather than relabelling historical documents. |
| Doctoral governance intake | Programme Director endorsement → OUMGC verification → Faculty PGC → MJPAU | Prerequisites are application-specific. Do not require a PGR12 report for an unrelated PGR01/PGR02 case. |
| Approved supervisory appointment | Authorized operational handoff issues appointment/notification and records acceptance separately | Creates the supported relationship and, where configured, candidature-level payment record. Do not invent approval or acceptance evidence. |
| Research development | Candidate and appointed Main/Co-Supervisor | Shared progress/PGR03, draft exchanges, discussions and meetings scoped to the candidature. Ethics approval precedes data collection. |
| PGR12-1 Proposal Defence readiness | Candidate application/documents; supervisor submits the PGR12-1 readiness report and applicable assessor nominations | Complete upstream package enables PD review. Turnitin is not a PGR12-1 requirement merely because it exists for Viva. |
| PGR12-2 Viva readiness | Candidate thesis/application package; supervisor submits PGR12-2 readiness recommendation | Thesis, actual word count and relevant Turnitin data belong to the same application/cycle. Readiness does not itself generate payment eligibility. |
| PD review | Active programme-appointed, non-conflicted PD | Reads the exact submitted supervisor report, records separate PD remarks, and performs only assigned/authorized actions. |
| PGC/MJPAU panel governance | Faculty PGC consideration followed by the applicable MJPAU approval/conditions | Nomination/PGC selection is not a substitute for the required appointment approval. |
| Session preparation | OUMGC operational tasks with appointed academics | Approved appointments, acceptance/COI, scheduling, dispatch, reading deadlines and chair/logistics remain dependency-aware. |
| Proposal assessment | Appointed Assessor | PGR11-1; chair records PGR11-2. Use Assessor terminology. |
| Viva examination | Appointed Examiner | PGR09; chair records PGR09-1. Use Examiner terminology. |
| Outcomes and corrections | Authorized outcome release; candidate submits amended work and response | PD: PGR11-3 and PGR11-04. Viva: PGR09-2 and PGR09-4. Retain source panel/chair reports. |
| Verification and review | Supervisor verifies; appointed Reviewer reviews the correction package | Approval or further correction is recorded for the exact round. PGR09-3 supports the unsatisfactory/further-review path as defined by the source form. |
| Extensions | Candidate owns the request | Do not turn a supervisor/admin display into the candidate's request. Approval authority must follow the approved route. |
| Result/completion handoff | OUMGC and the designated Examination/committee authorities | Preserve the approved result package and UEC/Senate context where required; do not equate a reviewer click with every final institutional approval. |
| Payment | OUMGC → Budget Coordinator/faculty budget → Director OUMGC → Finance | Separate academic eligibility, instruction submission and Finance-confirmed payment. No redundant PD payment verification. |

### Governance and calendar constraints

- Complete submission and supervisor approval by month-end are required for the following month's cycle. Incomplete packages carry forward. PGC is normally in the second week; MJPAU normally at month-end. Use actual configured meeting dates, not fabricated dates.
- Supportive PGC decision such as **Diperakukan** enables same-governance-cycle MJPAU eligibility. Non-supportive/remediation outcomes do not automatically enter MJPAU.
- PGC and MJPAU meeting numbers are independent. Same cycle does not mean identical meeting references.
- **Diluluskan:** appropriate execution can proceed. **Diluluskan dengan Syarat:** condition-clearance work can proceed; dependent execution waits. **Ditangguhkan:** remediation/follow-up. **Tidak Diluluskan/Ditolak:** no normal execution path.
- Preserve **one decision → one handoff → dependent team tasks** and decision provenance.
- Proposal Defence and Viva reading baseline: **one calendar month**. Tie the operational reading clock to actual dispatch/access under the approved scheduling workflow; a due-date label is not proof of dispatch.
- PD outcome limits: minor corrections up to 3 months, major up to 6 months, resubmission up to 12 months. Do not copy these automatically to Viva if its specific outcome policy differs.
- Semester codes: YY + 1/2/3 for Jan/May/Sep (261/262/263; 271/272/273). Level 6 = doctoral; Level 5 = Master and Postgraduate Diploma.
- Preserve approved candidature-duration, registration, fee-clearance and publication rules. Missing source evidence is not “cleared.” Publication requirements for intakes 191 onward apply before final thesis corrections, not as an invented universal PGR12-2 entry gate. Turnitin for Viva is below 30% through the Learning Centre; do not hardcode a candidate's score.

### Panel and nomination decisions

- Non-staff professional doctorate panel: 1 internal + 1 external. Non-staff PhD panel: 1 internal + 2 externals. Staff-candidate academic panels are all external.
- Latest PO PhD external nomination requirement: non-staff at least 3 nominees for selection of 2; staff at least 4, preferably 5, for selection of 3 external members. “Preferably 5” is not a hard minimum of 5.
- Preserve the PGR12-1 supervisor assessor-nomination workflow already approved. Do not infer ownership of every Viva nomination submission from it.
- Multi-nominee schema work is deferred. Professional-doctorate nomination minima and unconfirmed nomination ownership must not be guessed. Do not introduce unapproved rankings.
- Staff status alone does not route a case to Dean. Preserve genuinely justified conflict/authority routing. Do not invent delegation to bypass a blocked PD.
- Chairperson source workbook provides same-faculty eligibility, rotation, availability, conflict/clash checks and retained history. Treat its parameters as source configuration to reconcile; do not convert an automated nomination into an appointment or silently rewrite weights.

## 6. Access, reports, profiles and documents

### Programme Director

Authorization requires canonical programme resolution **and an active PD assignment for the actual academic**. Exact known aliases may resolve an identity; broad substring, faculty matching, prototype `assignedProgrammes`, or presence in a programme registry does not grant authority.

Apply the same policy to lists, counters, direct dossier entry, report retrieval and endorsement/return/rejection. A PD who is the candidate's Main or Co-Supervisor cannot self-endorse, including through an alias, altered title, voluntary conflict bypass or a falsified caller name. Supervisor-role readiness authoring remains available where authorized.

Incomplete upstream PGR12 applications do not appear anywhere in the PD Action Centre, including All Programme Cases. They remain visible to their authorized candidate/supervisor/admin routes. Preserve completed historical cases according to the approved eligibility policy; do not demand a fresh draft/report merely to retain their history.

Where genuinely waiting with Faculty Dean: retain only the authorized completed-case dossier visibility applicable to that route, show Awaiting Faculty Dean Review, exclude from actionable pending counts, and block PD decisions in UI and action layer. Blocked actions leave case state, timeline and persisted data unchanged.

No active PD assignment: say so. Do not show Queue Cleared as if an assigned programme queue were completed.

### Submitted supervisor reports

Provide View Supervisor’s PGR12-1 Report and View Supervisor’s PGR12-2 Recommendation in the authorized review dossier as appropriate. Retrieval requires the exact application, application type, current submission cycle/version, submitted status and caller authority.

Display all submitted section comments, certifications/recommendation, author identity and recorded date/version in a readable scrollable/resizable read-only viewer. No boilerplate substitution for empty submitted fields. No draft/other-candidate/prior-cycle substitution. Archived reports must be explicitly identified as historical and separately authorized.

Read-only means no editing, submission, autosave or mutation callbacks. Keep PD remarks separate. If absent, show Supervisor report not yet submitted for this application cycle. Preserve supervisor authoring independently.

### Academic profiles, capacity and discovery

Internal and external academics have profiles; profile/discovery supports supervisor and panel nomination. Eligibility for a particular role is separate from discoverability. An internal academic cannot be nominated as an external assessor simply because they appear in the directory.

Rank limits: Professor 50; Associate Professor 45; Senior Lecturer 40; Lecturer 20. Resolve recorded rank, not title/name heuristics. Shared profile/workspace counts derive from supported active doctoral relationships under one defined counting policy. Preserve historical completions separately; do not treat unverified copied history as eligibility evidence.

Candidate discovery excludes restricted identity/contact/emergency/bank fields. An academic viewing their own private profile is a different access context. No fabricated institution when absent; display the authentic internal/external classification. Preserve existing Main/Co and VO collaboration scope.

### Documents and declarations

Appointment letters belong to the exact academic appointment and role, candidate and document version. Do not interpolate the current viewer into the recipient. A changed supervisor does not rewrite the old recipient. Historical access requires exact ownership and V1 scope, not active-candidate membership alone.

Show unissued/missing/sample documents accurately. A SnackBar is not a PDF download. Do not fabricate signatures, references, issue/approval dates, CV verification or acceptance evidence.

Candidate declaration, supervisor certification and PD decision are separate actions. Preserve “Candidate Declaration: X/15” and separate supervisor pending/verified status. PGR12-2 actual-word-count input is digits-only; blank drafts are allowed, final submission requires valid numeric input. The 85000 example is guidance, not a candidate value or a new universal thesis limit.

## 7. Payment rules that must not change during these repairs

| Rule | Approved value/behavior |
|---|---|
| Regular internal OUM academic | No additional supervision, assessor or examiner honorarium; no external honorarium bank-registration requirement. |
| External classification | Necessary for the applicable external rate, but does not by itself establish payable entitlement. |
| Configured entitlement | Require authoritative payable configuration (`isPayableEntitlementConfigured` or equivalent existing gate). No arbitrary claim creation from task completion. |
| Supervisor record | Exactly one system-generated record per approved payable supervisory appointment/candidature. Phase 1 and Phase 2 are components, not separate duplicate claims. |
| Acceptance | Mandatory readiness gate, separate from appointment approval and payment-record existence. |
| Supervisor Phase 1 | Full RM2,000; configured shared RM1,000. Appointed Reviewer approves post-PD corrections: PGR11-3 + PGR11-04. |
| Supervisor Phase 2 | Full RM5,500; configured shared RM2,750. Appointed Reviewer approves post-Viva corrections: PGR09-2 + PGR09-4. |
| External PD Assessor | RM300; PGR11-1 submitted and PD session conducted, subject to other entitlement/acceptance gates. |
| External Viva Examiner | RM700; PGR09 submitted and Viva session conducted, subject to other gates. |
| Reviewer | RM150 only when appointed Reviewer is one of the external Assessors/Examiners; do not invent the unresolved precise completion trigger. |
| No corrections | Supervisor payment-readiness treatment requires OUM confirmation. Do not create an automatic release route. |
| Lead-Co/VO special sharing | Preserve existing approved configured treatment. Unconfirmed allocation details remain unresolved, not inferred from names or role labels. |
| Finance reconciliation | Immutable CLM-YYYY-NNNN; match by claim identity and evidence; handle unmatched, amount mismatch, duplicate and already-paid cases. Authorized manual confirmation is distinct from guessing. |

Preserve neutral workflow distinctions: Not Initiated; Pending Eligibility Confirmation; Academic Task Completed; Ready for OUMGC Payment Processing; OUMGC Processing; Faculty-Budget Endorsement; Director OUMGC Approval; Submitted to Finance; Awaiting Finance Confirmation; Paid. Submission to Finance is not payment confirmation. Display changes must not mutate entitlement, status, amount or claim ownership.

## 8. Source databases and import relationships

The following sources were actually located and read for this brief. This is not a claim that every historical attachment or the current Windows repository has been audited. Antigravity must reconcile its local inventory with these sources and the source documents already retained in the project.

| Source | Verified contents / purpose | Relationship to ORBIT |
|---|---|---|
| `Copy of DOCTORATE MASTER DATABASE_STARTING 252.xlsx` | `DOCTORATE MASTER DB` spans candidate identity/programme, supervision, PD, Viva, correction, reviewer, examination handoff and payment-instruction fields | Operational source snapshot; decompose into linked entities without overwriting source provenance. |
| Same workbook: `DB_SV & CO SV INT`, `DB_SV & CO SV EXT` | Supervisor, Appointed As, candidate matric, MJPAU/reference/date and related correspondence fields; external sheet includes payment components | Academic/candidate joins, appointment-role and document sources; do not turn every row into a new person. |
| Same workbook: `DB ASSESSOR`, `DB EXAMINER` | Case/candidate, programme, panel members, internal/external classifications and references | Separate assessment/examination appointments linked to case/session/cycle. |
| Same workbook: `DB EXT_REVIEWER_PD`, `DB EXT_REVIEWER_VIVA` | Reviewer, candidate, due date, panel/chair reports and corrected proposal/thesis references | Reviewer assignment and evidence package for the proper correction process. |
| Same workbook: `STAFF MASTER (INT)` | Key name, standard name, email, phone, faculty, field/expertise | Internal academic identity/affiliation source; protect private contact fields. |
| Same workbook: `REF` | Programme code/name/faculty/level, faculty codes and course/stage mappings | Reconcile registry mapping against these factual source fields. |
| Same workbook: `CHAIRPERSON`, `PVT_MASTER_STAGE`, word-count tabs | Chair history, derived stage summary, word-count references | History/configuration/derived views; pivot totals are not independent transactions or policy authority. |
| `doctoral master database.xlsx`, `Sheet1` | Separate flat doctoral source snapshot with similar lifecycle columns | Compare provenance and field coverage; do not assume it is identical to, or automatically supersedes, the multi-sheet workbook. |
| `PD_VIVA Chairperson Nomination System 2026.xlsx` | Monthly sheets; `FOR OUMGC USE`; faculty pools; `CHAIRPERSON ENGINE`, `CALC`, `SOURCE`, `RECORDS`, `ANALYTICS`, `USER GUIDE` | Preserve operational input, calculation, archive and nomination roles separately. A computed suggestion is not an issued appointment. |

### Direct source mapping evidence

The multi-sheet workbook's `REF` table and both doctoral data snapshots identify:

| Faculty code | Source faculty name | Observed doctoral programme mapping |
|---|---|---|
| FBM | Faculty of Business and Management | DBA; PhD (Business Administration) |
| FOE / governed FoE alias | Faculty of Education | EdD; PhD (Education); PhD (Early Childhood Education) |
| FTAS | Faculty of Technology and Applied Sciences | Doctor of Nursing; PhD (Science) |
| FCA | Faculty of Computing and Analytics | PhD (Information Technology) |
| FSSH | Faculty of Social Sciences and Humanities | PhD (Arts), including the 220/310 distinctions shown in source references |

“Faculty of Communication & Arts” for FCA is not supported by these inspected sources. Correct conflicting prototype mappings through the existing controlled registry mechanism within authorized scope. Do not infer an individual's faculty or PD appointment solely from their programme interest or a mismatched prototype persona. The Arts variants must not be collapsed if doing so loses source distinctions. PhD Engineering remains within approved V1 scope even if absent from this particular source snapshot; do not invent its faculty/PD mapping to fill that gap.

### Import constraints

- The historical “1,083 rows” statement is not a unique-candidate count. Repeat candidate rows can represent RESUBMISSION/process cycles. These inspected sheets contained 1,082 non-empty rows after the first header row; that mechanical count does not establish unique candidates or complete import-ready records.
- Preserve raw source filename/version, sheet/row and original values. Retain separate person/candidature/application/cycle/appointment identities and the mapping between them.
- Do not deduplicate by name or student ID alone. Do not create a new person for every row. Reconcile repeated rows against process type, cycle, dates and recorded events; unresolved matches stay flagged.
- The snapshots differ. Do not merge or overwrite conflicts based solely on filename, upload time or a guessed “latest” label.
- The multi-sheet snapshot contains spreadsheet errors such as `#REF!` and `#N/A`. Treat these as source-quality problems, not valid IDs, false approvals, zero balances, no-supervisor facts or completed actions. A displayed formula error cannot grant authority.
- Appointment letter, appointment acceptance and MJPAU approval have separate source columns. Keep them separate during import and display.
- Academic source-name normalization supports explicit verified aliases; it does not authorize first-name matches. Reject ambiguous identity joins.
- No source workbook or live browser data migration is authorized by this brief. Create/read a mapping inventory first; preserve original files unchanged.

## 9. Current UAT fixture decisions and limits

These are latest PO-approved prototype expectations, not audited production appointments.

| Persona | Current doctoral roster | Rank/capacity expectation |
|---|---|---|
| Prof. Dr. Hamzah Ibrahim | Ahmad Razak Bin Ismail; Chong Mei Ling; Kavitha a/p Rajan; Siti Hajar binti Osman — Main Supervisor | Professor; 4 active, 50 maximum, 46 available; External Malaysian Academic. |
| Assoc. Prof. Dr. Noraini Ahmad | Ahmad Razak and Siti Hajar — Co-Supervisor | Associate Professor; 2 active, 45 maximum, 43 available. |
| Prof. Dr. David Wong | No supported active supervisees in the latest corrected UAT roster | Professor; 0 active, 50 available. Earlier David–Chong interpretation is superseded. No invented transfer history. |
| Dr. Faridah Binti Hassan | No supported active supervisees in this UAT roster | Latest implementation report identifies Senior Lecturer; verify the actual identity/rank source before applying 40. Do not resolve her to Faridah Yusof. |

- David's nine historical completions came from a copied template. Retain unverified provenance; do not label verified or self-declared or use them as proven supervision experience.
- David has no reported active canonical PD appointment. Preserve his other legitimate academic access without inventing a PD assignment.
- Dr. Hazalina Hashim is reported as the canonical PhD (IT) PD, but the selectable persona is missing. Distinguish registry-tested authority from a browser-positive UAT result; do not manufacture an assignment or report to close the coverage gap.
- Faridah Hassan, Faridah Yusof and candidate Fatimah binti Hassan are different identities. `CAND-8831` was reported to belong to Fatimah in `GOV-APP-002`; it must not label Lee Mei Ling.
- Lee Mei Ling: candidate/staff `STAFF-2020-044`; internal application `APP-2026-0109`; displayed reference `ORB-PGR12-2026-098`; Main Supervisor Prof. Dr. Tan Chong Hin; staff candidate; upstream PGR12-1 report/readiness incomplete. Use the displayed reference in UAT. `CGS-2023-0109` was admitted to be an invented report identifier. Do not renumber records.
- Lee waits with the supervisor upstream; staff status alone does not justify Dean referral. PhD (IT) programme faculty comes from FCA/Computing and Analytics source evidence. This does not move David's personal affiliation.
- Grace Wong's Master's records must not be used to supply a doctoral appointment-letter UAT fixture for either Faridah persona.
- Distinguish Kavitha a/p Rajan in the supervisor fixture from similarly named application candidates. Do not merge them by a shared first name.
- Siti Hajar's PGR12-2 fixture uses her actual bound dossier, including `Full_Thesis_Dissertation_Draft.pdf`, `Learning_Centre_Turnitin_Report.pdf` and the configured 18.0% score. Preserve candidate/cycle binding and draft validation.

## 10. Open decisions and deferred work

Do not silently resolve these during regression closure:

- Unconfirmed professional-doctorate external nomination minima; unconfirmed nomination ownership outside the already-approved PGR12-1 supervisor workflow; deferred multi-nominee schema.
- Precise Reviewer RM150 completion trigger and supervisor No Correction payment-readiness treatment.
- Unconfirmed Lead-Co/VO payment allocation details beyond configured approved behavior.
- Conflicting academic/faculty/PD assignments that cannot be reconciled from explicit PO decisions and actual source records. Source evidence now resolves FCA's faculty name, but it does not prove every person's assignment.
- Historical completions or approval/acceptance/document evidence absent from source records.
- Positive browser-UAT coverage gaps where no authorized persona or submitted report exists.
- Real appointment PDF generation/printing and document archiving where buttons only show notifications.
- Production integrations, Master's V2 and Phase 3 Batch 2 remain outside the current repair scope.

For a genuine unresolved business decision, present one concise question with the exact affected record, evidence and operational consequence. Do not reopen settled decisions, bundle unrelated approvals, or stop useful independent work.

## 11. Verification, runtime and closure discipline

### Current reported checkpoint—not independently verified repository state

At the latest report before this brief: focused suites 25 + 10 passed; full suite **784 passed, 10 failed**; analyzer 0 errors, 0 warnings, 40 infos; server reported PID 7908 on port 8080 after the one authorized refresh. These values are historical reports to reconcile, not constants to force into new output. PID must be rechecked before any future authorized process action.

### Required method

1. Inspect the existing full-run failure output. For each of the ten failures record test, expected/actual, implicated change and disposition. No generic “legacy baseline” dismissal without evidence.
2. Fix actual regressions. Change an obsolete test expectation only when an explicit approved decision changed the intended behavior. Do not remove tests, weaken guards, skip failures, fabricate a fixture or lower counts merely to obtain green output.
3. Run the directly affected tests as changes are made. When the known failures are resolved, run the full suite once for this closure. Re-run only if a relevant change/failure requires it. Await running tasks rather than starting duplicate full suites.
4. Report exact completed test counts, failure names, commands and exit status. Report analyzer errors, warnings and infos separately. “Clean diff check” means whitespace validation, not an unchanged Git tree.
5. Verify the served project/build and entry routes before browser UAT. Check both `#/supervision` and `#/supervisor_workspace` where used. Check selected academic ID, not just the label. If the source and browser disagree, investigate route, loaded build and retained state before changing more fixtures.
6. Observe the affected browser journey: profile/roster/capacity, appointments/recipient, relevant reports and PD no-assignment state. Include exact persona and visible reference. If browser access is unavailable, report expected results as expected; do not call them observed.
7. Existing empty-state tests do not prove positive report viewing. Existing owner tests do not prove another similarly named persona. Include the specific cross-persona/cross-cycle/blocked-action risks touched by this change.

### Completion criteria for this bounded batch

- Latest approved four-persona roster, role and capacity behavior is consistent across affected shared views.
- No cross-persona letter/report exposure or recipient substitution, including direct retrieval and route changes.
- Source-backed faculty mapping is used consistently; unresolved personal assignments grant no invented authority.
- Incomplete cases stay upstream; unauthorized/self-conflicted/wrong-authority actions produce no mutation.
- Each full-suite failure is resolved or specifically escalated with evidence. An unexplained failing suite is not a completed regression closure.
- No new analyzer errors/warnings from the batch; infos accurately reported; `git diff --check` passes.
- Runtime/browser evidence is clearly separated from source/test evidence. Remaining unfinished features are named once and not called complete.

Use one concise final report: outcome, changed files, evidence table, remaining decision/limitation, next authorized step. Do not end with “awaiting results” and also claim those results passed. Do not start another repair cycle for cosmetic wording after these conditions are met.

## 12. Standing execution boundaries

- Preserve all existing uncommitted work and protected milestones.
- No commit, push, merge, tag, reset, revert, checkout, clean, force operations or blanket Accept All/Reject All. Read-only Git inspection and diff checks are allowed.
- No execution or modification of `scratch/fix_supervisor_views.dart`.
- No browser storage reset or silent persisted-data rewrite. A stale persisted schema needs a concrete, reviewable migration plan, not a reset disguised as a fix.
- The earlier one-time runtime refresh authorization has been consumed. No new restart or unrelated process termination under this brief. Any future refresh requires its own explicit authorization and verified listener/project scope.
- No Phase 3 Batch 2, production data imports, new institutional assignments or unapproved feature expansion.
- No actual emails, invitations, payments or external notifications under this brief.
- Retain review/permission settings. Do not enable Always Proceed or weaken access controls.
- Routine reversible code/documentation work within the authorized correction scope should proceed without repeated confirmation. Ask only where a real missing policy, authority or destructive action requires a decision.

## 13. Sources and scope of this consolidation

Read for this brief:

1. `ORBIT_Project_Charter_v1.0.docx` — 24 July 2026: integrated-platform purpose and stakeholders.
2. `Process Flow for System Development-phd(1).docx` — 9 July 2026: original candidate, supervisor, programme, administration and assessment process relationships. Later approved rules supersede older wording/rates/timing.
3. `ORBIT_V1_Development_Chronology_Record_16Sep2026.docx`: authority hierarchy, original blueprint lineage and one-purpose/one-screen architecture.
4. `ORBIT_V1_Revised_Delivery_Plan_to_30Nov2026.docx`: end-to-end V1 scope and release-quality expectations; the schedule is a historical approved plan, not proof of current delivery status.
5. `ORBIT_Master_Continuation_Handover_20Sep2026.md`: shared case state, role architecture, doctoral governance, same-cycle progression, independent meeting numbering and protected milestones. Its old Daily Inspiration stop point and Git closure instructions are superseded by the current task/guardrails.
6. The three source workbooks listed in section 8: inspected read-only for sheets, headers, process relationships, faculty mappings and source-quality observations; not a complete validation of every personal record or formula.
7. Visible PO decisions, reports and screenshots through 3 October 2026, including the latest clarification placing all four prototype supervisees under Hamzah and Ahmad/Siti under Noraini as Co-Supervisor.
8. Retrieved prior ORBIT decision context concerning candidate-owned extensions, role/lifecycle scope, same-cycle governance and approved payment milestones. It supplements the named source files; agent summaries remain subordinate to direct PO instructions.

The July charter/process blueprint and the latest PO decisions are being consolidated, not replaced. This brief does not assert that every historical attachment, institutional system or line of the Windows codebase has been inspected. It explicitly identifies source gaps so Antigravity cannot fill them with invented facts.
