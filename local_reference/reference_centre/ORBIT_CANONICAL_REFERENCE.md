# ORBIT CANONICAL REFERENCE CENTRE
## Master Data, Organisational Relationships, Research Lifecycle, Candidature Policy, Finance Architecture & Analytics Foundation

**Document Version:** 1.0.1 (Canonical Master — Data Integrity Corrected)  
**Effective Date:** 27 September 2026  
**Status:** Authoritative Architectural Point of Reference (Phase 1 Baseline)  
**Custodian:** Product Owner & Antigravity Lead Systems Architecture  

---

> [!IMPORTANT]
> ### MANDATORY FUTURE DEVELOPMENT INSTRUCTION
> This document is the **primary human-readable architectural point of reference** for the ORBIT Platform.  
> 
> Before introducing, modifying, or inferring any institutional relationship, workflow routing, governance authority, policy parameter, master-data mapping, payment trigger, Research Stage, Programme definition, Faculty affiliation, or analytics query scope:
> 1. **Consult this document first.**
> 2. **Consult its cited authoritative source dataset where relevant.**
> 3. If required institutional master data is missing, **STOP** and report **`DATA SOURCE REQUIRED (DSR)`**.
> 4. If a policy rule is not explicitly resolved herein, **STOP** and report **`POLICY CONFIRMATION REQUIRED (PCR)`**.
> 5. **NEVER** substitute mock, demo, or seed data assumptions for institutional truth.

---

## TABLE OF CONTENTS
1. [Source-of-Truth Hierarchy](#1-source-of-truth-hierarchy)
2. [Canonical Faculty Registry](#2-canonical-faculty-registry)
3. [Canonical Programme Code Normalization & Registry](#3-canonical-programme-code-normalization--registry)
4. [Academic Programme Level Standards](#4-academic-programme-level-standards)
5. [Canonical Semester Code Algorithm & Calendar Model](#5-canonical-semester-code-algorithm--calendar-model)
6. [Academic Programme & Research Subject Architecture](#6-academic-programme--research-subject-architecture)
7. [Academician Master & Professional Classification](#7-academician-master--professional-classification)
8. [Effective-Dated Organisational Roles & Assignments](#8-effective-dated-organisational-roles--assignments)
9. [Institutional Governance Hierarchy & Workflow Routing](#9-institutional-governance-hierarchy--workflow-routing)
10. [Cross-Faculty Supervision Architecture](#10-cross-faculty-supervision-architecture)
11. [Canonical Candidate Master & Dynamic Assessment Attempt Model](#11-canonical-candidate-master--dynamic-assessment-attempt-model)
12. [Legacy Operational Master Ingestion & Provenance Architecture](#12-legacy-operational-master-ingestion--provenance-architecture)
13. [Canonical Research Stage Lifecycle & Resubmission Loops](#13-canonical-research-stage-lifecycle--resubmission-loops)
14. [Doctoral Candidature Durations & The Dual-Clock Principle](#14-doctoral-candidature-durations--the-dual-clock-principle)
15. [Graduate-On-Time (GOT) Advisory Planning Framework](#15-graduate-on-time-got-advisory-planning-framework)
16. [Authoritative Financial Architecture, Honoraria & Payment Lifecycle](#16-authoritative-financial-architecture-honoraria--payment-lifecycle)
17. [Multi-Dimensional Budget & Cost Centre Analytics Scope](#17-multi-dimensional-budget--cost-centre-analytics-scope)
18. [Role-Based Analytics & Executive Views](#18-role-based-analytics--executive-views)
19. [Data Ingestion, Staging & Integrity Pipeline](#19-data-ingestion-staging--integrity-pipeline)
20. [Open Items Register](#20-open-items-register)
21. [Canonical Decision Change Log](#21-canonical-decision-change-log)

---

## 1. SOURCE-OF-TRUTH HIERARCHY

The ORBIT Platform enforces a strict, six-level precedence hierarchy for all data definitions, business logic, workflow triggers, and schema migrations. In any scenario where definitions conflict, the higher-level source strictly overrides the lower-level source.

```mermaid
graph TD
    L1["LEVEL 1: Explicit Current Product Owner Decisions"] -->|Overrides| L2["LEVEL 2: Approved OUM Institutional Master/Reference Datasets"]
    L2 -->|Overrides| L3["LEVEL 3: Approved OUM Forms, Policies, Rubrics & Governance Rules"]
    L3 -->|Overrides| L4["LEVEL 4: Canonical ORBIT Reference Centre (This Document)"]
    L4 -->|Overrides| L5["LEVEL 5: Historical Process-Flow / GOT Planning Illustrations"]
    L5 -->|Overrides| L6["LEVEL 6: Existing ORBIT Mock / Demo / Seed Data"]
    
    style L1 fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px
    style L2 fill:#e3f2fd,stroke:#1565c0,stroke-width:2px
    style L4 fill:#fff3e0,stroke:#e65100,stroke-width:2px
    style L6 fill:#ffebee,stroke:#c62828,stroke-width:1px
```

*   **Level 1: Explicit Current Product Owner Decisions**  
    Formal directives, audit closures, and policy confirmations issued directly by the Product Owner during project milestones.
*   **Level 2: Approved OUM Institutional Master / Reference Datasets**  
    Authoritative Excel/CSV master registers supplied by OUMGC / Faculties (e.g., `PROGRAMS BY FACULTY.xlsx`, `dean_by_faculty.xlsx`, `research_subject_by_program.xlsx`, `budget_costcentre_coordinator_by_faculty.xlsx`).
*   **Level 3: Approved OUM Forms, Policies, Rubrics & Governance Sources**  
    Official University Academic Regulations, Postgraduate Handbooks, PGR form templates (PGR09, PGR11-1, PGR12-1, PGR12-2), and Senate-approved rubrics.
*   **Level 4: Canonical ORBIT Reference Centre**  
    This document (`local_reference/reference_centre/ORBIT_CANONICAL_REFERENCE.md`) and its associated formal schema specifications.
*   **Level 5: Historical Process-Flow / GOT Planning Illustrations**  
    Infographics, PDF swimlanes, and journey maps used for general orientation and advisory timelines.
*   **Level 6: Existing ORBIT Mock / Demo / Seed Data**  
    Static UI fixtures, test data fixtures, and scratch mocks.  
    *CORE INVARIANT:* Mock/demo/seed data must **NEVER** override, mutate, or dictate institutional master/reference rules.

---

## 2. CANONICAL FACULTY REGISTRY

The University operates exactly five (5) academic faculties. All student candidatures, academic programmes, budget accounts, and academic appointments must resolve to one of these five authoritative faculties.

| Faculty ID | Canonical Code | Abbreviation | Official Faculty Name | Operating Cost Centre |
|---|:---:|:---:|---|:---:|
| `FAC-01` | **`FAC-FBM`** | **FBM** | **Faculty of Business & Management** | `"5410"` |
| `FAC-02` | **`FAC-FSSH`** | **FSSH** | **Faculty of Social Sciences and Humanities** | `"5420"` |
| `FAC-03` | **`FAC-FoE`** | **FoE** | **Faculty of Education** | `"5430"` |
| `FAC-04` | **`FAC-FTAS`** | **FTAS** | **Faculty of Technology & Applied Sciences** | `"5440"` |
| `FAC-05` | **`FAC-FCA`** | **FCA** | **Faculty of Computing & Analytics** | `"5450"` |

### Explicit Exclusions & Classifications
*   **`FBSS`**, **`FEH`**, and **`FAMS`** are legacy/deprecated codes and are **excluded from canonical ORBIT architecture**.
*   **"Faculty of Health Sciences"** is classified as non-authoritative for current ORBIT; all Nursing programmes (`MN`, `DN`) belong strictly to `FAC-FTAS`.
*   **"Faculty of Communication & Arts"** is classified as non-authoritative legacy mock data; the code `FCA` uniquely and exclusively designates `Faculty of Computing & Analytics`.
*   No developer or subagent may invent Faculty aliases or split existing faculties without Level 1 Product Owner authorization.

---

## 3. CANONICAL PROGRAMME CODE NORMALIZATION & REGISTRY

### 3.1 Normalization Formatting Standard
All Programme Codes ingested, displayed, or used in relational keys must follow the canonical normalization rule:
1.  **Uppercase for Machine Keys:** Normalized codes must be uppercase (e.g., `PHD`, `DBA`, `EDD`, `DN`).
2.  **No Internal Whitespace in PhD Codes:** Whitespace between `PHD` and parenthesized specializations is removed (e.g., `PHD (ARTS)` $\to$ `PHD(ARTS)`).
3.  **Parentheses Binding:** Parentheses attach directly to the degree prefix without space (e.g., `PHD(BA)`, `PHD(IT)`).
4.  **Hyphenated Specialisation:** Hyphens are used exclusively for approved stream/specialization suffixes (e.g., `PHD(ARTS)-220`, `PHD(ARTS)-310`).
5.  **Display Code Preservation:** The Programme Master display code (specifically including `MEd`) is preserved for human UI presentation. `MEd` must **NOT** be transformed to `MED`.
6.  **Audit Provenance:** Raw legacy source strings (`sourceProgrammeCode`) must be preserved in staging logs for audit trace.

### 3.2 Canonical Programme Master Directory (34 Programmes)

Derived directly from [`local_reference/master_data/PROGRAMS BY FACULTY.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/PROGRAMS%20BY%20FACULTY.xlsx):

#### A. Level 6 — Doctoral Programmes (11 Programmes)

| # | Normalized Canonical Code | Master Display Code | Official Academic Programme Name | Owning Faculty | Level Code |
|:---:|---|---|---|:---:|:---:|
| 1 | **`DBA`** | DBA | Doctor of Business Administration | `FAC-FBM` | `6` |
| 2 | **`PHD(BA)`** | PHD (BA) | Doctor of Philosophy (Business Administration) | `FAC-FBM` | `6` |
| 3 | **`PHD(ARTS)`** | PHD (ARTS) | Doctor of Philosophy (Arts) | `FAC-FSSH` | `6` |
| 4 | **`PHD(ARTS)-220`** | PHD (ARTS)-220 | Doctor of Philosophy (Arts) - Stream 220 | `FAC-FSSH` | `6` |
| 5 | **`PHD(ARTS)-310`** | PHD (ARTS)-310 | Doctor of Philosophy (Arts) - Stream 310 | `FAC-FSSH` | `6` |
| 6 | **`EDD`** | EDD | Doctor of Education | `FAC-FoE` | `6` |
| 7 | **`PHD(EDU)`** | PHD (EDU) | Doctor of Philosophy (Education) | `FAC-FoE` | `6` |
| 8 | **`PHD(ECE)`** | PHD (ECE) | Doctor of Philosophy (Early Childhood Education) | `FAC-FoE` | `6` |
| 9 | **`DN`** | DN | Doctor of Nursing | `FAC-FTAS` | `6` |
| 10 | **`PHD(SC)`** | PHD (SC) | Doctor of Philosophy (Science) | `FAC-FTAS` | `6` |
| 11 | **`PHD(IT)`** | PHD (IT) | Doctor of Philosophy (Information Technology) | `FAC-FCA` | `6` |

#### B. Level 5 — Master & Postgraduate Diploma Programmes (23 Programmes)

| # | Normalized Canonical Code | Master Display Code | Official Academic Programme Name | Owning Faculty | Level Code |
|:---:|---|---|---|:---:|:---:|
| 1 | **`MBA`** | MBA | Master of Business Administration | `FAC-FBM` | `5` |
| 2 | **`MM`** | MM | Master of Management | `FAC-FBM` | `5` |
| 3 | **`MHRM`** | MHRM | Master of Human Resource Management | `FAC-FBM` | `5` |
| 4 | **`MCC`** | MCC | Master of Corporate Communication | `FAC-FSSH` | `5` |
| 5 | **`MEST`** | MEST | Master of English Studies | `FAC-FSSH` | `5` |
| 6 | **`MIST`** | MIST | Master of Islamic Studies | `FAC-FSSH` | `5` |
| 7 | **`MC`** | MC | Master of Counselling | `FAC-FSSH` | `5` |
| 8 | **`MPSY`** | MPSY | Master of Psychology | `FAC-FSSH` | `5` |
| 9 | **`PGDT`** | PGDT | Postgraduate Diploma in Teaching | `FAC-FoE` | `5` |
| 10 | **`MEd`** | MEd | Master of Education | `FAC-FoE` | `5` |
| 11 | **`MIDT`** | MIDT | Master of Instructional Design and Technology | `FAC-FoE` | `5` |
| 12 | **`SPBM`** | SPBM | Sarjana Pendidikan Bahasa Melayu | `FAC-FoE` | `5` |
| 13 | **`MTESL`** | MTESL | Master of Education in Teaching English as a Second Language | `FAC-FoE` | `5` |
| 14 | **`MECHE`** | MECHE | Master of Early Childhood Education | `FAC-FoE` | `5` |
| 15 | **`MFM`** | MFM | Master of Facility Management | `FAC-FTAS` | `5` |
| 16 | **`MOSHRM`** | MOSHRM | Master of Occupational Safety and Health Risk Management | `FAC-FTAS` | `5` |
| 17 | **`MQM`** | MQM | Master of Quality Management | `FAC-FTAS` | `5` |
| 18 | **`MPM`** | MPM | Master of Project Management | `FAC-FTAS` | `5` |
| 19 | **`MHS`** | MHS | Master of Health Sciences | `FAC-FTAS` | `5` |
| 20 | **`MN`** | MN | Master of Nursing | `FAC-FTAS` | `5` |
| 21 | **`MIT`** | MIT | Master of Information Technology | `FAC-FCA` | `5` |
| 22 | **`MMC`** | MMC | Master of Multimedia Communication | `FAC-FCA` | `5` |
| 23 | **`MDS`** | MDS | Master in Data Science | `FAC-FCA` | `5` |

**Total Master Directory Count:** **23 (Level 5) + 11 (Level 6) = 34 Programmes.**

### 3.3 Explicit Code Exclusions
The following codes are **excluded from canonical ORBIT architecture**:
*   ❌ `PHD-CS`, `PHD-SCI`, `PHD-BUS`, `PHD-ENG`, `DED`
*   ❌ `ME`, `MMKT`, `MAF`, `MAP`, `MIS`, `MEC`, `MED` *(must use `MEd`)*, `MECE`, `MISE`, `MS`, `MMGT`, `MEP`, `MIT(ST)`, `MIT(CT)`, `MIT(IS)`

---

## 4. ACADEMIC PROGRAMME LEVEL STANDARDS

The University classifies postgraduate offerings into two distinct Programme Level Codes:

```
Programme Level Code 5  -->  Master & Postgraduate Diploma Programmes
Programme Level Code 6  -->  Doctoral Programmes
```

*   **Level 5 Scope:** All Master's degrees by research, mixed-mode, or coursework, as well as Postgraduate Diplomas (specifically including `PGDT` — Postgraduate Diploma in Teaching).
*   **Level 6 Scope:** All Doctor of Philosophy (`PHD(...)`) streams and Professional Doctorates (`DBA`, `EDD`, `DN`).
*   *Invariant:* Programme Level Code directly dictates examination structure, honoraria rates, reading periods, and candidate maximum candidature durations.

---

## 5. CANONICAL SEMESTER CODE ALGORITHM & CALENDAR MODEL

### 5.1 Algorithmic Formula
OUM operates on three (3) standard academic semesters per calendar year. Semester Codes are computed algorithmically without requiring hardcoded static tables:

$$\text{Semester Code} = \text{YY} + \text{Semester Number}$$

Where:
*   $\text{YY}$ = Two-digit calendar year (e.g., `26` for 2026, `27` for 2027).
*   $\text{Semester Number} \in \{1, 2, 3\}$:
    *   **`1`** = **January Semester**
    *   **`2`** = **May Semester**
    *   **`3`** = **September Semester**

### 5.2 Programme-Level Semester Code
For operational cohort tracking and fee/stage gating, the composite code is formed by prefixing the Programme Level Code:

$$\text{Programme-Level Semester Code} = \text{Programme Level Code} + \text{Semester Code}$$

*   `5261` = Master / Postgraduate Diploma (`5`) in January 2026 (`261`)
*   `6261` = Doctoral (`6`) in January 2026 (`261`)
*   `6262` = Doctoral (`6`) in May 2026 (`262`)
*   `6263` = Doctoral (`6`) in September 2026 (`263`)

---

## 6. ACADEMIC PROGRAMME & RESEARCH SUBJECT ARCHITECTURE

### 6.1 Relational Model
*   **Faculty (1) $\to$ (Many) Programme:** Every Programme is owned by exactly one Faculty.
*   **Programme (1) $\to$ (Many) ProgrammeSubject $\leftarrow$ (1) Subject:** Programmes link to one or more research/project subject codes.
*   **Candidate $\to$ Programme $\to$ Owning Faculty:** Candidate Faculty affiliation is **strictly derived** via the enrolled Programme. Candidate Faculty is never an independent, editable source of truth.

```mermaid
erDiagram
    FACULTY ||--o{ PROGRAMME : "owns"
    PROGRAMME ||--o{ PROGRAMME_SUBJECT : "configures"
    SUBJECT ||--o{ PROGRAMME_SUBJECT : "assigned to"
    PROGRAMME ||--o{ CANDIDATE : "enrols"
    CANDIDATE }o--|| FACULTY : "derived via Programme"
```

### 6.2 Authoritative Research Subject Registry
Derived from [`local_reference/master_data/research_subject_by_program.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/research_subject_by_program.xlsx):

#### Doctoral Research Subjects:
*   `DBA`: `BPDD7201` (Doctoral Research 1 - Proposal) / `BPDD7202` (Doctoral Research 2 - Thesis)
*   `PHD(BA)`: `BPDD7203-1` (Doctoral Research 1 - Proposal) / `BPDD7203-2` (Doctoral Research 2 - Thesis)
*   `PHD(ARTS)`: `APRP7204-1` (Thesis - Proposal) / `APRP7204-2` (Thesis)
*   `PHD(ARTS)-220`: `APRP7204-1` (Thesis - Proposal) / `APRP7204-2` (Thesis)
*   `PHD(ARTS)-310`: `APRP7204-1` (Thesis - Proposal) / `APRP7204-2` (Thesis)
*   `EDD`: `HPDT7100-1` (Dissertation - Proposal) / `HPDT7100-2` (Dissertation - Report)
*   `PHD(EDU)`: `HPES7023` (Seminar: Research Proposal) / `HPES7033` (Doctoral Seminar: Research Report)
*   `PHD(ECE)`: `HPEC8452-1` (Proposal) / `HPEC8452-2` (Thesis)
*   `DN`: `NPND7201-2` (Dissertation - Proposal) / `NPND7201-6` (Dissertation)
*   `PHD(SC)`: `SPPD7103` (Proposal Defense) / `SPTS7103` (Thesis)
*   `PHD(IT)`: `CPPD7103` (Proposal Defense) / `CPTS7103` (Thesis)

#### Master Project Subjects:
*   `MBA`: `BMPP6106` (Master's Project) | `MM`: `BMPP6106` | `MHRM`: `BMPP6106`
*   `MCC`: `AMKP5217` (Research Project) | `MEST`: `HMES5266` (Research in English Studies II)
*   `MIST`: `AMST5106` (Kertas Projek) | `MC`: `AMCW5103` (Counselling Research Project)
*   `MPSY`: `AMKP5217` (Research Project) | `PGDT`: `HPGD4606` (Practicum)
*   `MEd`: `HMER6016` (Master's Project) | `MIDT`: `HMCD6307` (Master's Project)
*   `SPBM`: `HMML5516` (Kertas Projek) | `MTESL`: `HMET7236` (Project Paper)
*   `MECHE`: `HMEC5516` (Master's Project) | `MFM`: `SMFM5256` (Master's Project)
*   `MOSHRM`: `SMOP5206` (Project) | `MQM`: `SMQP5106` (Master's Project)
*   `MPM`: `EMPP5203` (Master's Project I) / `EMPP5204` (Master's Project II)
*   `MHS`: `MMRP7226` (Research Project) | `MN`: `NMRP5203` (Research Project 1) / `NMRP5306` (Research Project 2)
*   `MIT`: `CMPJ6103` (Master Project Paper I) / `CMPJ6206` (Master Project Paper II)
*   `MMC`: `CMPJ6106` (Master Project) | `MDS`: `CMMP6003` (Data Science Project I) / `CMMP6106` (Data Science Project II)

---

## 7. ACADEMICIAN MASTER & PROFESSIONAL CLASSIFICATION

### 7.1 Unified Academic Identity Invariant
There is exactly **ONE** canonical `Academic` entity per human academician in ORBIT. 
An academician may hold multiple simultaneous or sequential roles (Supervisor, Co-Supervisor, Assessor, Examiner, Reviewer, Dean, Programme Director, PGC Member, Budget Coordinator) through **appointments and assignments**, without creating duplicate person records.

### 7.2 Professional Classification & Payment Treatment

```mermaid
classDiagram
    class Academic {
        +String academicId
        +String staffNumber
        +String fullName
        +String email
        +InstitutionalRelationship institutionalRelationship
        +AcademicCategory academicCategory
        +AcademicRank academicRank
        +PaymentTreatment paymentTreatment
        +Integer supervisionCapacity
    }
    class InstitutionalRelationship {
        <<enumeration>>
        INTERNAL
        EXTERNAL
    }
    class PaymentTreatment {
        <<enumeration>>
        SALARIED_INTERNAL
        DIRECT_HONORARIUM
    }
    Academic --> InstitutionalRelationship
    Academic --> PaymentTreatment
```

| Academic Classification | Institutional Relationship | Academic Category | Payment Treatment | Honorarium Eligibility |
|---|:---:|:---:|:---:|---|
| **Regular Internal Academic** | `INTERNAL` | `REGULAR_FACULTY` | `SALARIED_INTERNAL` | **Non-Payable** (Core salaried workload; tagged `INTERNAL_NON_PAYABLE`). |
| **Adjunct Professor** | `INTERNAL` | `ADJUNCT_PROFESSOR` | `DIRECT_HONORARIUM` | **Payable** direct honoraria per approved rates. |
| **External Academic** | `EXTERNAL` | `EXTERNAL_ACADEMIC` | `DIRECT_HONORARIUM` | **Payable** direct honoraria per approved rates. |

*Critical Rule:* Do **NOT** encode `INTERNAL = NON-PAYABLE` as a universal rule. Adjunct Professors are internal by institutional relationship but are entitled to direct honoraria (`DIRECT_HONORARIUM`).

### 7.3 Supervision Capacity Standards by Academic Rank
Supervision workload quotas are strictly enforced across active doctoral candidatures:

| Academic Rank | Maximum Doctoral Supervisee Capacity |
|---|:---:|
| **Professor** | **50** |
| **Associate Professor** | **45** |
| **Senior Lecturer** | **40** |
| **Lecturer** | **20** |

*Canonical Profile Verification (Prof. Hamzah):*
*   `Academic Classification`: External Malaysian Academic (`EXTERNAL` / `DIRECT_HONORARIUM`)
*   `Academic Rank`: Professor
*   `Primary Faculty Association`: Faculty of Education (`FAC-FoE`)
*   `Total Capacity`: **50** | `Active Doctoral Supervisees`: **4** | `Available Capacity`: **46**

---

## 8. EFFECTIVE-DATED ORGANISATIONAL ROLES & ASSIGNMENTS

All organisational governance positions in ORBIT are modeled as **effective-dated assignment entities** containing `effectiveFrom`, `effectiveTo`, and `isActive` attributes. Historical queries resolve the specific role holder active during the relevant academic semester.

### 8.1 Current Canonical Institutional Role Holders

#### A. Faculty Deans (`DeanAssignment`)
*Source:* [`local_reference/master_data/dean_by_faculty.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/dean_by_faculty.xlsx)

| Faculty Code | Assigned Dean Name | Academic Rank / Title | Assignment Status |
|:---:|---|---|:---:|
| `FAC-FBM` | **Prof. Dr. Ahmad Hj. Zainuddin** | Professor / Dean | Active |
| `FAC-FSSH` | **Assoc. Prof. Dr. Che Pee bin Samsudin** | Associate Professor / Dean | Active |
| `FAC-FoE` | **Assoc. Prof. Dr. Azizan bin Md. Noor** | Associate Professor / Dean | Active |
| `FAC-FTAS` | **Prof. Dr. Mohamad Afzhan bin Khan** | Professor / Dean | Active |
| `FAC-FCA` | **Prof. Dr. Ir. Hjh. Safiah binti Ahmad** | Professor / Dean | Active |

#### B. Faculty Budget & Cost Centre Coordinators (`BudgetCoordinatorAssignment`)
*Source:* [`local_reference/master_data/budget_costcentre_coordinator_by_faculty.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/budget_costcentre_coordinator_by_faculty.xlsx)

| Faculty Code | Cost Centre (String) | Operating Budget Code (String) | Assigned Coordinator Name |
|:---:|:---:|:---:|---|
| `FAC-FBM` | `"5410"` | `"611004"` | **Norazlina binti Abdul Aziz** |
| `FAC-FSSH` | `"5420"` | `"611004"` | **Siti Hajar binti Mohd Nor** |
| `FAC-FoE` | `"5430"` | `"611004"` | **Faridah binti Mat Hassan** |
| `FAC-FTAS` | `"5440"` | `"611004"` | **Zulhasni bin Othman** |
| `FAC-FCA` | `"5450"` | `"611004"` | **Nurul Ain binti Mohamad** |

#### C. Postgraduate Committee Leadership (`PgcMembership`)
*Source:* [`local_reference/master_data/pgc_members_by_faculty.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/pgc_members_by_faculty.xlsx)
*   **Chairperson, University PGC:** Director, OUM Graduate Centre (**Prof. Dr. Santhi Raghavan**)
*   **Faculty PGC Representatives:** Deans and appointed senior academic representatives from all 5 Faculties.

#### D. Programme Directors (`ProgrammeDirectorAssignment`)
*Source:* [`local_reference/master_data/programme_director_by_programme.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/programme_director_by_programme.xlsx)  
34 active programme director assignments mapping all Level 5 and Level 6 offerings to designated academic leads.

---

## 9. INSTITUTIONAL GOVERNANCE HIERARCHY & WORKFLOW ROUTING

### 9.1 Three Governance Bodies & Their Canonical Mandates

```mermaid
flowchart TD
    subgraph Governance Responsibilities
        PGC["PGC (Postgraduate Committee)<br><b>MANDATE: Considers & Recommends</b>"]
        MJPAU["MJPAU (Majlis Pengajian Akademik Universiti)<br><b>MANDATE: Formally Approves & Appoints</b>"]
        OUMGC["OUMGC (OUM Graduate Centre)<br><b>MANDATE: Administers & Coordinates</b>"]
    end
    
    PGC -->|Submits Recommendations| MJPAU
    MJPAU -->|Issues Formal Appointments| OUMGC
    OUMGC -->|Executes Workflow & Payments| Candidate["Candidate Lifecycle"]
```

*   **PGC (Postgraduate Committee):** Holds the mandate to **consider and recommend** supervision appointments, examination panels, research titles, and academic progression exceptions.
*   **MJPAU (Majlis Pengajian Akademik Universiti):** Holds statutory university authority to **formally approve and appoint academic appointments** (Supervisors, Assessors, Examiners, and Reviewers).  
    *(Prohibition: Do NOT state that MJPAU "confers candidature status/outcomes" without explicit Level 1 confirmation).*
*   **OUMGC (OUM Graduate Centre):** Holds the mandate to **administer and coordinate** all postgraduate processes, candidate workflows, committee secretariats, and payment batching.

### 9.2 Conflict-of-Interest Verification Routing (PGR12 Stage Gating)
*   **Standard Verification:** When `Supervisor != Programme Director` $\implies$ The assigned **Programme Director** performs readiness review and verification.
*   **Conflict-of-Interest Guard:** When `Supervisor == Programme Director` $\implies$ Verification is routed automatically to the **Faculty Dean**.
*   *Rule:* Dean verification is restricted strictly to confirmed conflict triggers and is not a blanket substitute for standard Programme Director routing.

---

## 10. CROSS-FACULTY SUPERVISION ARCHITECTURE

### 10.1 Policy Status
*   **Identifier:** **`PCR-CROSS-FACULTY`**
*   **Classification:** **`POLICY CONFIRMATION REQUIRED`**
*   **Scope:** The exact cross-faculty governance sign-off chain (e.g., Owning Dean $\to$ Supervisee Dean $\to$ PGC $\to$ MJPAU) is currently unconfirmed by the Product Owner.

### 10.2 Architectural Provision
The data model supports all cross-faculty metadata attributes without automating unconfirmed governance routes:
```sql
ALTER TABLE supervision_appointment ADD COLUMN is_cross_faculty BOOLEAN DEFAULT FALSE;
ALTER TABLE supervision_appointment ADD COLUMN cross_faculty_justification TEXT;
ALTER TABLE supervision_appointment ADD COLUMN expertise_match_evidence TEXT;
ALTER TABLE supervision_appointment ADD COLUMN approval_authority VARCHAR(64);
ALTER TABLE supervision_appointment ADD COLUMN approved_by VARCHAR(64);
ALTER TABLE supervision_appointment ADD COLUMN approved_at TIMESTAMP WITH TIME ZONE;
```

---

## 11. CANONICAL CANDIDATE MASTER & DYNAMIC ASSESSMENT ATTEMPT MODEL

### 11.1 The Unique Candidate Invariant
**ONE Canonical `Candidate` Record per Unique Institutional Student ID.**

Under no circumstances is a new `Candidate` record created to record an examination resubmission, stage repeat, or second assessment cycle.

```mermaid
erDiagram
    CANDIDATE ||--o{ APPLICATION_CASE : "submits"
    CANDIDATE ||--o{ RESEARCH_ASSESSMENT_ATTEMPT : "undertakes"
    CANDIDATE ||--o{ SUPERVISION_APPOINTMENT : "guided by"
    CANDIDATE ||--o{ CANDIDATE_STAGE_HISTORY : "progresses"
    CANDIDATE ||--o{ PAYMENT_RECORD : "incurs"
    
    RESEARCH_ASSESSMENT_ATTEMPT ||--o{ PANEL_APPOINTMENT : "examined by"
    RESEARCH_ASSESSMENT_ATTEMPT ||--o{ REVIEWER_APPOINTMENT : "verified by"
    RESEARCH_ASSESSMENT_ATTEMPT ||--o{ CORRECTION_LOG : "requires"
```

### 11.2 Repeatable Assessment Attempt Entity Schema

```sql
CREATE TABLE research_assessment_attempt (
    assessment_attempt_id     VARCHAR(64) PRIMARY KEY,
    candidate_id              VARCHAR(64) NOT NULL REFERENCES candidate(candidate_id),
    application_case_id       VARCHAR(64) NOT NULL REFERENCES application_case(application_case_id),
    assessment_type           VARCHAR(32) NOT NULL, -- 'PROPOSAL_DEFENCE', 'VIVA_VOCE'
    attempt_no                INTEGER NOT NULL DEFAULT 1, -- 1, 2, 3...
    submitted_at              TIMESTAMP WITH TIME ZONE,
    session_date              DATE,
    outcome_code              VARCHAR(32), -- 'PD-PASS', 'PD-RESUB', 'VV-PASS', 'VV-RESUB'
    progression_gate          VARCHAR(64),
    previous_attempt_id       VARCHAR(64) REFERENCES research_assessment_attempt(assessment_attempt_id),
    created_at                TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_candidate_attempt UNIQUE (candidate_id, assessment_type, attempt_no)
);
```

*   **Dynamic Attempt Numbering:** `attemptNo` is data-driven (`1`, `2`, `3`...). 
*   **Prohibition:** Do **NOT** hardcode `2nd PD` or `2nd Viva` as separate, rigid stage models.

---

## 12. LEGACY OPERATIONAL MASTER INGESTION & PROVENANCE ARCHITECTURE

### 12.1 Source Classification & Immutability
[`doctoral_master_database.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/master_data/doctoral_master_database.xlsx) (1,082 data rows, 1,048 unique Student IDs) is classified as an **Immutable Legacy Operational Master / Migration Source**.

### 12.2 Provenance & Ingestion Rules
1.  **Zero Source Mutation:** Raw legacy source rows are never deleted, overwritten, or modified.
2.  **Staging Ingestion:** All rows are loaded into `stg_legacy_doctoral_master` with original row indices and string values intact.
3.  **Exact Duplicate Handling:** Identical copy rows (23 detected in master) are marked `EXCLUDED_FROM_CANONICAL_INGESTION` in staging and omitted from canonical candidate creation.
4.  **Resubmission Reconciliation:** Rows sharing a Student ID with materially different assessment dates, panels, or resubmission outcomes (19 rows detected) are ingested as sequential `AssessmentAttempt` records (`attemptNo = 1, 2...`) under the single `Candidate`.

---

## 13. CANONICAL RESEARCH STAGE LIFECYCLE & RESUBMISSION LOOPS

### 13.1 Clear Architectural Separation
The research lifecycle separates four independent concepts:
1.  **Current Research Stage** *(Where the candidate currently sits in the pipeline)*
2.  **Latest Outcome Code** *(The grade/decision resulting from the latest assessment)*
3.  **Attempt Number** *(Data-driven iteration counter: 1, 2, 3...)*
4.  **Progression Gate** *(Formal milestone clearance allowing stage transition)*

*Prohibition:* Never define `Stage = RESUBMISSION`. Resubmission is an **outcome** that routes the candidate through a remediation loop.

### 13.2 The 19 Canonical Research Stages

Derived authoritatively from [`ORBIT_Research_Stage_Canonical_Reference_v1.md`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/process_flows/ORBIT_Research_Stage_Canonical_Reference_v1.md) and [`ORBIT_Research_Stage_Canonical_v1.xlsx`](file:///c:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/process_flows/ORBIT_Research_Stage_Canonical_v1.xlsx):

| # | Stage Code | Canonical Research Stage Name | Lifecycle Phase | Progression Gate Description |
|:---:|:---:|---|---|---|
| 1 | **`PRE-01`** | **Coursework / Pre-Research Requirements** | Pre-Research | Completion of prerequisite coursework & research methodology modules |
| 2 | **`PRP-01`** | **Topic Identification & Supervisor Appointment** | Proposal Phase | Formal MJPAU appointment of Supervisor & Co-Supervisor(s) |
| 3 | **`PRP-02`** | **Research Proposal Development** | Proposal Phase | Supervisor endorsement of proposal readiness (PGR12-1) |
| 4 | **`PRP-03`** | **Proposal Under Assessment** | Proposal Phase | External PD Assessor panel appointment & report review |
| 5 | **`PRP-04`** | **Proposal Defence** | Proposal Phase | Conduct of Proposal Defence session & panel outcome decision |
| 6 | **`PRP-05`** | **Post-Proposal Defence Correction** | Proposal Phase | Reviewer formal approval of Post-PD correction matrix |
| 7 | **`PRP-R1`** | **Proposal Redevelopment for Resubmission** | Proposal Repeat Loop | Revision of proposal following `PD-RESUB` outcome |
| 8 | **`PRP-R2`** | **Proposal Resubmitted for Assessment** | Proposal Repeat Loop | Resubmission of proposal & panel re-notification |
| 9 | **`PRP-R3`** | **Repeat Proposal Defence** | Proposal Repeat Loop | Conduct of Repeat Proposal Defence session (`attemptNo = 2+`) |
| 10 | **`THS-01`** | **Thesis Research & Writing** | Thesis Phase | Fieldwork, data collection, analysis & thesis drafting |
| 11 | **`THS-02`** | **Thesis Under Examination** | Thesis Phase | Supervisor endorsement (PGR12-2) & Examiner panel evaluation |
| 12 | **`VVA-01`** | **Viva Voce** | Viva Phase | Conduct of Viva Voce oral examination & panel outcome decision |
| 13 | **`VVA-02`** | **Post-Viva Correction** | Viva Phase | Reviewer formal approval of Post-Viva correction matrix |
| 14 | **`VVA-R1`** | **Thesis Revision for Resubmission** | Viva Repeat Loop | Major thesis revision following `VV-RESUB` outcome |
| 15 | **`VVA-R2`** | **Thesis Resubmitted for Examination** | Viva Repeat Loop | Resubmission of revised thesis & panel re-examination |
| 16 | **`VVA-R3`** | **Repeat Viva Voce** | Viva Repeat Loop | Conduct of Repeat Viva Voce examination (`attemptNo = 2+`) |
| 17 | **`CMP-01`** | **Final Thesis Submission & Completion Clearance** | Completion Phase | Hardbound/digital thesis deposit & library/financial clearance |
| 18 | **`CMP-02`** | **Completed / Eligible for Graduation** | Completion Phase | Senate endorsement of degree conferment |
| 19 | **`CMP-03`** | **Graduated** | Completion Phase | Formal convocation & award issuance |

**Total Canonical Stages:** Exactly **19**.  
*Prohibition:* Do **NOT** introduce `PRP-06`, `VVA-03`, `VVA-04`, or `VVA-05`.

```mermaid
flowchart LR
    subgraph Proposal Phase
        P1["PRE-01<br>Coursework"] --> P2["PRP-01<br>Supervisor Appt"]
        P2 --> P3["PRP-02<br>Proposal Dev"]
        P3 --> P4["PRP-03<br>Under Assess"]
        P4 --> P5["PRP-04<br>PD Session"]
        P5 -->|Pass / Minor / Major| P6["PRP-05<br>Post-PD Correction"]
        
        P5 -->|PD-RESUB| PR1["PRP-R1<br>Redevelopment"]
        PR1 --> PR2["PRP-R2<br>Resubmitted"]
        PR2 --> PR3["PRP-R3<br>Repeat PD"]
        PR3 --> P6
    end
    
    P6 --> T1["THS-01<br>Thesis Writing"]
    T1 --> T2["THS-02<br>Under Exam"]
    
    subgraph Viva Phase
        T2 --> V1["VVA-01<br>Viva Voce"]
        V1 -->|Pass / Minor / Major| V2["VVA-02<br>Post-Viva Correction"]
        
        V1 -->|VV-RESUB| VR1["VVA-R1<br>Revision"]
        VR1 --> VR2["VVA-R2<br>Resubmitted"]
        VR2 --> VR3["VVA-R3<br>Repeat Viva"]
        VR3 --> V2
    end
    
    V2 --> C1["CMP-01<br>Clearance"]
    C1 --> C2["CMP-02<br>Eligible"]
    C2 --> C3["CMP-03<br>Graduated"]
```

### 13.3 Proposal Defence & Viva Resubmission Loops
*   **PD Resubmission Path:**  
    $\text{PRP-04} \xrightarrow{\text{Outcome: PD-RESUB}} \text{PRP-R1} \to \text{PRP-R2} \to \text{PRP-R3 (Repeat PD)} \to \text{PRP-05 (Corrections)}$  
    *(Increments `attemptNo = previousAttemptNo + 1`)*
*   **Viva Voce Resubmission Path:**  
    $\text{VVA-01} \xrightarrow{\text{Outcome: VV-RESUB}} \text{VVA-R1} \to \text{VVA-R2} \to \text{VVA-R3 (Repeat Viva)} \to \text{VVA-02 (Corrections)}$  
    *(Increments `attemptNo = previousAttemptNo + 1`)*
*   *Gate Rule:* A Resubmission outcome strictly blocks progression into subsequent lifecycle phases (`THS-01` or `CMP-01`) until the repeat assessment is completed and corrections are approved by the appointed Reviewer.

### 13.4 Candidate Stage History Invariant
`CandidateStageHistory` maintains an immutable audit trail of all transitions:
```sql
CREATE TABLE candidate_stage_history (
    stage_history_id       VARCHAR(64) PRIMARY KEY,
    candidate_id           VARCHAR(64) NOT NULL REFERENCES candidate(candidate_id),
    stage_code             VARCHAR(32) NOT NULL,
    entered_at             TIMESTAMP WITH TIME ZONE NOT NULL,
    exited_at              TIMESTAMP WITH TIME ZONE,
    entered_semester_code  VARCHAR(8) NOT NULL,
    exited_semester_code   VARCHAR(8),
    trigger_event          VARCHAR(64) NOT NULL,
    attempt_no             INTEGER NOT NULL DEFAULT 1,
    outcome_code           VARCHAR(32),
    progression_gate       VARCHAR(64),
    created_at             TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);
```

---

## 14. DOCTORAL CANDIDATURE DURATIONS & THE DUAL-CLOCK PRINCIPLE

### 14.1 Standard Candidature Durations
*   **Normal Doctoral Duration:** **12 Semesters** (4 Calendar Years).
*   **Standard Maximum Duration:** **24 Semesters** (8 Calendar Years).
*   *Study Extension Rule:* Continuation beyond 24 semesters requires formal Senate Study Extension approval.

### 14.2 The Dual-Clock Principle
ORBIT maintains two distinct, independent timeline clocks for every research candidate:

```mermaid
gantt
    title Dual-Clock Architecture
    dateFormat  YYYY-MM
    section Candidature Clock
    Intake Semester (Clock Starts) :active, c1, 2026-01, 2034-01
    section Research Clock (EDD/DBA/DN)
    Coursework (Semesters 1-6)     :done, r1, 2026-01, 2028-01
    Supervisor Appointed (Clock Starts) :crit, active, r2, 2028-01, 2030-01
```

1.  **Candidature Clock (Institutional Clock):**
    *   **Start Point:** Official **Intake Semester** (Registration).
    *   **Purpose:** Measures total university enrolment duration against maximum study limits (24 semesters).
2.  **Research Clock (Academic Supervision Clock):**
    *   **Start Point:** Effective **Supervisor Appointment Semester** (MJPAU Approval).
    *   **Purpose:** Measures active research progress, stage milestones, reading periods, and supervisor workload.
    *   *INVARIANT:* The Candidature Clock and Research Clock are **NEVER** assumed to be identical.

### 14.3 Programme-Specific Research Timeline Policies
*   **Professional Doctorates (`EDD`, `DBA`, `DN`):**
    *   **Coursework Stage:** First 6 Semesters (2 Calendar Years).
    *   **Normal Research Stage:** 6 Semesters (2 Calendar Years).
    *   **Research Clock Start:** Begins upon formal Supervisor Appointment following coursework completion.
*   **Doctor of Philosophy Streams (`PHD(...)`):**
    *   **Coursework Stage:** Semester 1 (Research Methodology).
    *   **Normal Research Stage:** 12 Semesters (4 Calendar Years).
    *   **Research Clock Start:** Begins upon formal Supervisor Appointment in Semester 1.

---

## 15. GRADUATE-ON-TIME (GOT) ADVISORY PLANNING FRAMEWORK

### 15.1 Advisory-Only Invariant
The Graduate-On-Time (GOT) Roadmap provides **ideal planning guidance** for supervisors and candidates.  
*CRITICAL RULE:* Calendar time or semester rollover must **NEVER** automatically change a candidate's Current Research Stage. Stage transitions occur exclusively upon verified workflow triggers and approved progression gates.

### 15.2 Relative Timeline Milestones

#### Professional Doctorates (`EDD`, `DBA`, `DN`):
*   **Research Semester 1:** Research Proposal Construction (`PRP-01` / `PRP-02`)
*   **Research Semester 2:** Submit Proposal Defence (`PRP-02` / `PGR12-1` $\to$ `PRP-03`)
*   **Research Semester 3:** Proposal Defence Conducted & Corrections Completed (`PRP-04` $\to$ `PRP-05`)
*   **Research Semester 4:** Active Data Collection & Thesis Writing (`THS-01`)
*   **Research Semester 5:** Submit Thesis for Examination (`THS-02` / `PGR12-2`)
*   **Research Semester 6:** Viva Voce Conducted, Corrections Approved & Final Submission (`VVA-01` $\to$ `VVA-02` $\to$ `CMP-01`)

#### Doctor of Philosophy (`PHD(...)`):
*   **Research Semesters 1–2:** Proposal Construction & Literature Review (`PRP-01` / `PRP-02`)
*   **Research Semesters 3–4:** Proposal Defence & Post-PD Corrections Approved (`PRP-04` $\to$ `PRP-05`)
*   **Research Semesters 5–8:** Fieldwork, Empirical Data Collection & Analysis (`THS-01`)
*   **Research Semesters 9–10:** Thesis Finalization & Pre-Viva Review (`THS-01` $\to$ `THS-02`)
*   **Research Semesters 11–12:** Viva Voce Examination, Corrections Approved & Senate Award (`VVA-01` $\to$ `VVA-02` $\to$ `CMP-01` $\to$ `CMP-02`)

---

## 16. AUTHORITATIVE FINANCIAL ARCHITECTURE, HONORARIA & PAYMENT LIFECYCLE

### 16.1 Three Distinct Lifecycle Milestones

```
[1. Approved Payable Appointment]  --> System registers PaymentRecord (Status: REGISTERED)
               │
               ▼ (Academic accepts appointment terms)
[2. Payment Eligibility Initiated] --> Entitlement activated (Status: ELIGIBILITY_INITIATED)
               │
               ▼ (Role-specific academic milestone verified)
[3. Ready for OUMGC Processing]    --> Financial disbursement activated (Status: READY_FOR_PROCESSING)
```

*Prohibitions:*
*   Do **NOT** create the PaymentRecord only upon stage completion (it must be registered upon appointment approval).
*   Do **NOT** treat appointment acceptance as payment completion.
*   Do **NOT** implement an academic claim workflow (ORBIT operates purely on event-driven administrative readiness).

### 16.2 Authoritative Honoraria Schedule & Exact Triggers

| Role / Milestone | Configured Honorarium Rate | Eligibility Initiation Rule | Exact Payment Completion / Readiness Trigger | Explicit Non-Triggers (Must NOT Trigger Payment) |
|---|:---:|---|---|---|
| **Supervisor — Phase 1** *(Proposal Defence)* | **RM2,000** *(Full)*<br>**RM1,000** *(Shared)* | Supervisor accepts approved supervision appointment. | **Post-PD Correction is APPROVED by Appointed Reviewer** (Reviewer sign-off on matrix). | • PGR12-1 readiness submission.<br>• PD defence session conducted.<br>• Candidate submission of correction. |
| **Supervisor — Phase 2** *(Viva Voce)* | **RM5,500** *(Full)*<br>**RM2,750** *(Shared)* | Supervisor accepts approved supervision appointment. | **Post-Viva Correction is APPROVED by Appointed Reviewer** (Reviewer sign-off on matrix). | • PGR12-2 readiness submission.<br>• Viva Voce session conducted.<br>• Candidate submission of correction. |
| **External PD Assessor** | **RM300** | Assessor accepts approved assessor appointment. | **Proposal Defence Session has been CONDUCTED** (Session completion logged by Secretariat). | • PGR11-1 written report submission alone.<br>• Appointment acceptance alone. |
| **External Viva Examiner** | **RM700** | Examiner accepts approved examiner appointment. | **Viva Voce Session has been CONDUCTED** (Session completion logged by Secretariat). | • PGR09 written report submission alone.<br>• Appointment acceptance alone. |
| **External Reviewer** | **RM150** | Formally appointed External Assessor/Examiner accepts Reviewer appointment. | **Reviewer APPROVES the Relevant Correction Package** (Applies to Post-PD and Post-Viva corrections). | • Reviewer assignment.<br>• Receipt of correction matrix.<br>• Informal checking without formal appointment. |

*Supervisor Allocation Rule:* Configured amounts (`configuredAmount`) are stored directly on the payment record. A formally designated Lead Supervising Co-Supervisor may receive the full RM2,000 / RM5,500 where approved by MJPAU, rather than deriving payment strictly from role label strings.

### 16.3 Reviewer Eligibility Guard
*   **External Academic:** Formally appointed as Reviewer $\implies$ **RM150 Honorarium**.
*   **Regular Internal OUM Academic:** Acting as Reviewer $\implies$ **RM0 Honorarium** (`SALARIED_INTERNAL`).

### 16.4 Complete 12-Step End-to-End Payment Lifecycle

```mermaid
flowchart TD
    S1["1. Approved Payable Appointment (MJPAU)"] --> S2["2. Payment Record Created / Registered"]
    S2 --> S3["3. Academic Acceptance of Appointment"]
    S3 --> S4["4. Eligibility Initiated"]
    S4 --> S5["5. Awaiting Role-Specific Completion Trigger"]
    S5 --> S6["6. Ready for OUMGC Payment Processing"]
    S6 --> S7["7. OUMGC Processing & Batching"]
    S7 --> S8["8. Faculty / Budget Coordinator Endorsement"]
    S8 --> S9["9. Director OUMGC Approval"]
    S9 --> S10["10. Submitted to Finance"]
    S10 --> S11["11. Awaiting Finance Confirmation"]
    S11 --> S12["12. Paid (Reconciled)"]

    style S1 fill:#e1f5fe,stroke:#0288d1
    style S4 fill:#e8f5e9,stroke:#388e3c
    style S6 fill:#fff3e0,stroke:#f57c00
    style S10 fill:#f3e5f5,stroke:#7b1fa2
    style S12 fill:#e8f8f5,stroke:#00897b,stroke-width:2px
```

*Critical Financial Rule:* `Submitted to Finance != Paid`. Financial status remains `SUBMITTED_TO_FINANCE` until University Finance EFT transaction references are ingested and reconciled.

---

## 17. MULTI-DIMENSIONAL BUDGET & COST CENTRE ANALYTICS SCOPE

Every `PaymentRecord` maintains relational integrity with core institutional dimensions to support robust analytics:

$$\text{PaymentRecord} \longrightarrow \begin{cases}
\text{Academic (Payee)} & \to \text{Staff ID, IC/Passport, Bank, Tax Treatment} \\
\text{AcademicAppointment} & \to \text{Supervision, Assessor, Examiner, Reviewer Appointment} \\
\text{Candidate} & \to \text{Student ID, Matric, Research Title} \\
\text{Programme} & \to \text{Canonical Code, Level 5/6} \\
\text{Faculty} & \to \text{FBM, FSSH, FoE, FTAS, FCA} \\
\text{BudgetAccount} & \to \text{Cost Centres "5410"--"5450", Budget Code "611004"} \\
\text{Semester / Year} & \to \text{Academic Session (e.g., 261, 262), Financial Year}
\end{cases}$$

### Supported Expenditure Analytics:
1.  **Expenditure by Faculty:** Aggregated honoraria disbursements by Faculty and Cost Centre string (`"5410"` through `"5450"`).
2.  **Expenditure by Programme:** Cost analysis per academic degree (e.g., `DBA` vs. `PHD(IT)` vs. `EDD`).
3.  **Expenditure by Role:** Financial breakdown across Supervisors, Assessors, Examiners, and Reviewers.
4.  **Budget Code Utilization:** Tracking commitments and actual disbursements against string identifier `"611004"`.

---

## 18. ROLE-BASED ANALYTICS & EXECUTIVE VIEWS

The ORBIT analytics engine scopes data visibility strictly by organisational role:

| Stakeholder Role | Authoritative Visibility Scope | Supported Analytical Queries & Reports |
|---|---|---|
| **Faculty Dean** | Faculty-wide Scope (Owning Faculty) | • Total candidates under Faculty grouped by Research Stage.<br>• Faculty supervisor workload and remaining capacity quotas.<br>• Overall proposal defence and viva pass rates for the Faculty. |
| **Programme Director** | Assigned Programme Scope | • Active candidates enrolled in assigned Programme.<br>• External Assessors and Examiners appointed for the Programme in Semester `261`.<br>• Stage progression velocity against the GOT benchmark. |
| **Budget Coordinator** | Faculty Financial Scope | • Honoraria expenditure breakdown for Cost Centre `"5410"` in Semester `262`.<br>• Total pending vs. disbursed payments for Budget Code `"611004"`.<br>• Annual financial summary for external examiner disbursements. |
| **PGC Member** | Governance Review Scope | • Candidates pending supervision or examination panel consideration.<br>• Research stage repeat cycle cases requiring academic consideration / recommendation.<br>• Cross-faculty supervision applications requiring PGC consideration. |
| **OUMGC Leadership** | Institution-Wide Scope | • University-wide doctoral enrolment and stage distribution.<br>• Total honoraria disbursement across all 5 Faculties.<br>• National and international examiner distribution analytics. |

---

## 19. DATA INGESTION, STAGING & INTEGRITY PIPELINE

Future data ingestion from institutional databases or spreadsheets must execute through a six-phase integrity pipeline:

```
[SOURCE DATASET (XLSX/CSV)]
             │
             ▼
[1. RAW STAGING TABLE (stg_...)]  --> Preserves 100% of raw rows & original cell strings
             │
             ▼
[2. SCHEMA & TYPE VALIDATION]     --> Verifies headers, data types, date formats, non-nulls
             │
             ▼
[3. CANONICAL ID RESOLUTION]      --> Resolves normalized Programme Codes, Faculty IDs, Staff IDs
             │
             ▼
[4. BUSINESS INVARIANT AUDIT]     --> Validates 1:Many attempts, capacity limits, conflict rules
             │
             ▼
[5. EXCEPTION REPORTING]          --> Logs unmapped records (DSR / PCR) without halting pipeline
             │
             ▼
[6. AUTHORISED INGESTION]         --> Atomic commit to canonical ORBIT relational entities
             │
             ▼
[7. AUDIT TRAIL LOGGING]          --> Immutable record of ingestion user, timestamp, row counts
```

*Invariant:* Unknown or unmapped institutional values must **NEVER** silently create new canonical master entities. Unmapped values must generate an explicit Exception Report.

---

## 20. OPEN ITEMS REGISTER

The following items represent the **only** unresolved items requiring future external input:

| Item Code | Item Description | Classification | Impact & Status |
|---|---|:---:|---|
| **`DSR-01`** | **External Academician Master Dataset** | **`DATA SOURCE REQUIRED`** | Authoritative dataset containing external academic CVs, banks, and tax profiles is pending from OUMGC / HR. Architectural entities are decoupled and ready for ingestion. |
| **`PCR-CROSS-FACULTY`** | **Exact Cross-Faculty Supervision Governance Approval Route** | **`POLICY CONFIRMATION REQUIRED`** | Metadata schema attributes are supported; workflow routing automation is deferred until formal policy sign-off by Product Owner. |

*Resolved & Closed Items (Do NOT Re-Open):*
*   `PCR-01` (Faculty of Computing & Analytics - FCA Name): **CLOSED**.
*   `PCR-02` (Nursing Faculty Ownership - FTAS): **CLOSED**.
*   `PCR-PGDT` (PGDT Programme Level Code = 5): **CLOSED**.
*   `PCR-HONORARIA` (All honoraria rates, eligibility rules, and completion triggers): **CLOSED**.

---

## 21. CANONICAL DECISION CHANGE LOG

To prevent future sessions from reviving superseded assumptions, all architectural decisions are immutably logged below:

| Decision ID | Date | Decision Summary | Authoritative Source | Supersedes | Affected Architectural Area | Status |
|:---:|:---:|---|---|---|---|:---:|
| **`DEC-001`** | 2026-09-27 | FCA official name confirmed as "Faculty of Computing & Analytics". | Product Owner Directives | Legacy mock "Faculty of Communication & Arts" | Faculty Master | **LOCKED** |
| **`DEC-002`** | 2026-09-27 | Nursing programmes (`MN`, `DN`) confirmed under `FAC-FTAS`. | Product Owner Directives | Legacy "Faculty of Health Sciences" | Faculty & Programme Master | **LOCKED** |
| **`DEC-003`** | 2026-09-27 | PGDT confirmed as Programme Level Code = 5. | Product Owner Directives | Unresolved Level 5/6 ambiguity | Programme Level Standard | **LOCKED** |
| **`DEC-004`** | 2026-09-27 | One Candidate $\to$ Many `AssessmentAttempt` model locked; attempt numbers data-driven (`1, 2, 3...`). | Product Owner Directives | Duplicate Candidate rows for resubmissions | Candidate & Assessment Schema | **LOCKED** |
| **`DEC-005`** | 2026-09-27 | Supervisor Ph1 & Ph2 payments triggered by Reviewer approval of corrections. | Product Owner Directives | Payment on session conduct / report | Financial Architecture | **LOCKED** |
| **`DEC-006`** | 2026-09-27 | Assessor (RM300) & Examiner (RM700) payments triggered by Session Conducted. | Product Owner Directives | Payment on written report submission | Financial Architecture | **LOCKED** |
| **`DEC-007`** | 2026-09-27 | Reviewer honorarium (RM150) payable exclusively to external panel members appointed as Reviewer upon correction approval. | Product Owner Directives | Unconfirmed Reviewer honorarium | Financial Architecture | **LOCKED** |
| **`DEC-008`** | 2026-09-27 | Payment Lifecycle locked: Register $\to$ Accept (Initiate Eligibility) $\to$ Trigger $\to$ OUMGC Processing $\to$ Endorse $\to$ Approve $\to$ Submit $\to$ Paid. Claim workflow abolished. | Product Owner Directives | Academic claim submission workflow | Financial Lifecycle | **LOCKED** |
| **`DEC-009`** | 2026-09-27 | Programme Code normalization rule locked (uppercase, no whitespace in `PHD(...)`, hyphens for suffixes). | Product Owner Directives | Inconsistent string variations | Master Programme Registry | **LOCKED** |
| **`DEC-010`** | 2026-09-27 | `CGS` replaced with `OUMGC` across canonical architecture. | Product Owner Directives | Legacy `CGS` terminology | Governance & Organization | **LOCKED** |
| **`DEC-011`** | 2026-09-27 | Governance roles separated: PGC considers/recommends, MJPAU approves/appoints academic appointments, OUMGC coordinates. | Product Owner Directives | Generalized "Dean/PGC/CGS" approval | Governance Hierarchy | **LOCKED** |
| **`DEC-012`** | 2026-09-27 | Two duration clocks established: Candidature Clock (Intake) vs. Research Clock (Supervisor Appointment). | Product Owner Directives | Single identical timeline assumption | Candidature Duration Policy | **LOCKED** |
| **`DEC-013`** | 2026-09-27 | Legacy `doctoral_master_database.xlsx` classified as immutable migration source; raw source deletion prohibited. | Product Owner Directives | Physical row purging assumption | Migration & Provenance | **LOCKED** |
| **`DEC-014`** | 2026-09-27 | GOT roadmap designated as advisory guidance; calendar time never auto-advances Research Stage. | Product Owner Directives | Automatic time-based progression | Stage & Progression Model | **LOCKED** |
| **`DEC-015`** | 2026-09-27 | Cross-Faculty governance route isolated as `PCR-CROSS-FACULTY`; metadata schema enabled without hardcoded routing. | Product Owner Directives | Unverified cross-faculty routing | Governance & Supervision | **LOCKED** |
| **`DEC-016`** | 2026-09-27 | Canonical Research Stages locked to exactly 19 stages from `ORBIT_Research_Stage_Canonical_Reference_v1.md` (`PRE-01`, `PRP-01`–`PRP-05`, `PRP-R1`–`PRP-R3`, `THS-01`–`THS-02`, `VVA-01`–`VVA-02`, `VVA-R1`–`VVA-R3`, `CMP-01`–`CMP-03`). | Product Owner Directives | Unsupported stage codes | Research Stage Master | **LOCKED** |
| **`DEC-017`** | 2026-09-27 | Master Programme Registry locked to 23 Level 5 and 11 Level 6 programmes from `PROGRAMS BY FACULTY.xlsx`. | Product Owner Directives | Unsupported Level 5 codes | Master Programme Registry | **LOCKED** |
| **`DEC-018`** | 2026-09-27 | Budget Code `"611004"` and Cost Centres `"5410"`–`"5450"` established strictly as String identifiers. | Product Owner Directives | Numeric decimal formatting `611004.0` | Finance Architecture | **LOCKED** |

---
*End of ORBIT Canonical Reference Centre (Version 1.0.1)*
