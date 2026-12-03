# ORBIT Canonical Research Stage Reference — v1.0

**Authority:** Product Owner-approved ORBIT rules.  
**Purpose:** Canonical reference for doctoral research stages, PD/Viva outcomes, progression gates, resubmission loops, candidature duration, semester coding, and Graduate-on-Time (GOT) planning.

## 1. Core Principles

1. **Actual Research Stage** and **Ideal GOT Roadmap** are different concepts.
2. Actual stage changes only through authoritative workflow events, approvals, results, and verified transitions.
3. Calendar progression must **never** automatically advance a candidate's actual research stage.
4. **Resubmission is an outcome, not a stage.** It activates a dedicated repeat cycle and blocks progression to the next major phase.
5. Repeat PD/Viva attempts use data-driven `attemptNo` values (1, 2, 3, ...). Do not hardcode “2nd PD” or “2nd Viva”.

## 2. Doctoral Candidature Duration

- Normal total study duration: **12 semesters / 4 years**
- Standard maximum: **24 semesters / 8 years**
- Counted from: **Intake Semester**
- Beyond Semester 24: **Extension of Study Period required**

### Programme Groups

**DBA / EDD / DN**
- Coursework: first **6 candidature semesters**
- Normal research-stage duration: **6 semesters**
- Research-stage clock starts from: **effective Supervisor Appointment Semester**

**Other PhD Programmes**
- Coursework: **first candidature semester**
- Normal research-stage duration: **12 semesters**
- Research-stage clock starts from: **effective Supervisor Appointment Semester**

## 3. Semester Coding

### Canonical Semester Code
`YY + Semester Number`

- January = `1`
- May = `2`
- September = `3`

Examples:
- `261` = January 2026
- `262` = May 2026
- `263` = September 2026
- `271` = January 2027

### Programme-Level Semester Code
`Programme Level Code + Semester Code`

- Master = `5`
- Doctoral = `6`

Examples:
- `5261` = Master / January 2026
- `6261` = Doctoral / January 2026

Semester progression is algorithmic:
`... 261 → 262 → 263 → 271 → 272 → 273 ...`

## 4. Canonical Research Stages

| Code | Canonical Stage |
|---|---|
| PRE-01 | Coursework / Pre-Research Requirements |
| PRP-01 | Topic Identification & Supervisor Appointment |
| PRP-02 | Research Proposal Development |
| PRP-03 | Proposal Under Assessment |
| PRP-04 | Proposal Defence |
| PRP-05 | Post-Proposal Defence Correction |
| PRP-R1 | Proposal Redevelopment for Resubmission |
| PRP-R2 | Proposal Resubmitted for Assessment |
| PRP-R3 | Repeat Proposal Defence |
| THS-01 | Thesis Research & Writing |
| THS-02 | Thesis Under Examination |
| VVA-01 | Viva Voce |
| VVA-02 | Post-Viva Correction |
| VVA-R1 | Thesis Revision for Resubmission |
| VVA-R2 | Thesis Resubmitted for Examination |
| VVA-R3 | Repeat Viva Voce |
| CMP-01 | Final Thesis Submission & Completion Clearance |
| CMP-02 | Completed / Eligible for Graduation |
| CMP-03 | Graduated |

## 5. Outcome Definitions

### Proposal Defence
- `PD-MINOR` — Minor → Post-PD Correction
- `PD-MAJOR` — Major → Post-PD Correction
- `PD-RESUB` — Resubmission → Proposal Redevelopment for Resubmission

Current approved correction/resubmission timelines:
- Minor: ≤ 3 months
- Major: ≤ 6 months
- Resubmission: ≤ 12 months

### Viva Voce
- `VV-ACCEPT` — Accepted Without Modification → Completion Clearance
- `VV-MINOR` — Minor → Post-Viva Correction
- `VV-MAJOR` — Major → Post-Viva Correction
- `VV-RESUB` — Resubmission → Thesis Revision for Resubmission
- `VV-REJECT` — Reject → Terminal normal progression unless a separate approved governance/appeal process exists

## 6. Progression Gates

| Gate | Meaning |
|---|---|
| OPEN | Candidate continues within current phase according to workflow rules |
| CORRECTION_REQUIRED | Required correction must be completed before progression |
| RESUBMISSION_REQUIRED | Repeat submission/examination cycle required |
| AWAITING_VERIFICATION | Candidate action completed; verification pending |
| CLEARED_TO_PROGRESS | Required condition satisfied; next major stage may begin |
| TERMINAL | Normal research progression stops |

## 7. Proposal Resubmission Loop

`Proposal Defence`
→ outcome `RESUBMISSION`
→ `Proposal Redevelopment for Resubmission`
→ `Proposal Resubmitted for Assessment`
→ `Repeat Proposal Defence`

Candidate must **not** enter the thesis phase until a repeat PD outcome and required correction verification clear progression.

## 8. Viva Resubmission Loop

`Viva Voce`
→ outcome `RESUBMISSION`
→ `Thesis Revision for Resubmission`
→ `Thesis Resubmitted for Examination`
→ `Repeat Viva Voce`

Candidate must **not** enter final completion clearance until the repeat Viva cycle and any required correction verification clear progression.

## 9. Ideal GOT Roadmap — DBA / EDD / DN

Relative to the effective Supervisor Appointment Semester:

| Research Semester | Ideal Milestone |
|---:|---|
| 1 | Research Proposal Construction |
| 2 | Submit for Proposal Defence |
| 3 | PD Corrections Completed |
| 4 | Thesis Research & Writing |
| 5 | Submit for Viva Voce |
| 6 | Viva Corrections & Final Submission |

If a PD or Viva result is `RESUBMISSION`, the relevant repeat cycle overrides the ideal roadmap. The roadmap must not auto-advance the actual stage.

## 10. Ideal GOT Roadmap — PhD Programmes

| Research Semester(s) | Ideal Milestone |
|---|---|
| 1–3 | Research Proposal Construction |
| 4 | Submit Proposal Defence |
| 5 | PD Corrections Completed |
| 6–9 | Data Collection & Thesis Writing |
| 10 | Submit for Viva Voce |
| 11 | Viva Corrections & Final Submission |
| 12 | Completion / Clearance Window |

Normal PhD research-stage duration remains **12 semesters from Supervisor Appointment**.

## 11. Candidate Stage History Requirement

ORBIT must preserve stage history rather than storing only the current stage.

Suggested structure:

- `stageHistoryId`
- `candidateId`
- `stageCode`
- `enteredAt`
- `exitedAt`
- `semesterCode`
- `triggerEvent`
- `attemptNo`
- `outcomeId`
- `progressionGate`

This is required for historical analytics by programme, faculty, semester, and research stage.

## 12. Candidate-Facing GOT Planning

Future candidate view: **My Doctoral Journey — Graduate on Time Roadmap**

Display:
- Intake Semester
- Current Semester
- Candidature Semester No.
- Normal duration position
- Maximum candidature position
- Supervisor Appointment Semester
- Current Research Semester No.
- Ideal GOT milestones
- Completed milestones
- Current actual research stage
- Upcoming ideal milestone
- Planning variance

Do not label a candidate officially **OVERDUE** only because the ideal milestone was missed.

## 13. Source References

- `RESEARCH STAGE.xlsx`
- `OUM_Doctoral_Research_Journey_Timeline.pdf`
- `OUM_Doctoral_Research_Journey_Semester_Infographic.pdf`
- Product Owner decisions provided 27 September 2026

Where a source illustration is ambiguous, explicit Product Owner rules take precedence. Do not invent policy.
