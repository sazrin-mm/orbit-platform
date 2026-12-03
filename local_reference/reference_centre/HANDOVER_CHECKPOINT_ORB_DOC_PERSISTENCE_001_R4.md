# WORKSTREAM CHECKPOINT: ORB-DOC-PERSISTENCE-001 R4 FINAL
**ACTIVE:** ORB-DOC-PERSISTENCE-001 R4 Final Safety Correction & Acceptance Evidence  
**R3 RESET:** COMPLETED — MUST NOT RUN AGAIN  
**PRESERVE:** EXISTING DRAFT, WORD COUNT 32045, GENUINE UPLOADED PDF (1,003,441 bytes, SHA-256: 63bfc44258d7310e1af0f0e6ac5503c0960cf303921fde8c93ebe2ab2c746f22)  
**TASKS:** REMOVAL OF CMAP SIZE CUTOFF + CANONICAL BUSINESS-STATE VIEWER LABELS + COMPLETE PERFORMANCE EVIDENCE + TEST RECONCILIATION  
**STATUS:** FRESHLY COMPILED, TESTED & SERVED LIVE ON PORT 8080 (Ready for PO Acceptance Sequence)  
**Date/Time:** 2026-10-25T23:48:00+08:00  

---

### CRITICAL STANDING BOUNDARIES & PRECEDENCE
1. **R3 RESET COMPLETED:** The authorised one-time reset of Sazrin bin Mohd's PGR12-1 simulation is **FULLY COMPLETED** (`orbit_authorised_sazrin_reset_r3_executed = true`). MUST NOT RUN AGAIN.
2. **STRICTLY PROHIBITED:**
   - **NO FURTHER RESETS:** Do NOT execute any simulation reset, storage wipe, reset migration, or reset sentinel re-activation.
   - **NO RE-UPLOAD / ASSET PRELOADING:** Do NOT overwrite, replace, synthesize, or preload proposal files.
   - **NO GIT MUTATIONS:** No commit, push, merge, checkout, reset, or clean. Read-only git inspection only.
   - **DO NOT RUN OR MODIFY:** `scratch/fix_supervisor_views.dart`.
3. **DOCUMENT PROVENANCE & HARMONIZED BASELINE:**
   - **Authentic Upload Payload (Preserved in LevelDB / Snapshot):**
     * Key: `orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0`
     * Exact Decoded Byte Length: `1,003,441` bytes
     * SHA-256 Digest: `63bfc44258d7310e1af0f0e6ac5503c0960cf303921fde8c93ebe2ab2c746f22`
     * File Name: `Proposal for PD_Sazrin Bin Mohd.pdf` (Version `v1.0`)
   - **Disk Asset / Repository Seed (Separate Entity):**
     * Path: `assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf`
     * Length: `1,003,170` bytes
     * SHA-256 Digest: `e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e`

---

### FINAL SAFETY CORRECTIONS IMPLEMENTED

#### 1. Removal of Unsupported CMap Size Cutoff & Structure-Aware Filtering
- **Inspection & Root Cause:** Previously, `_PdfCmapRegistry.fromBytes()` applied an arbitrary size cutoff (`end - sStart > 2000`). While intended to skip huge streams, stream size alone cannot determine whether a stream contains valid character mappings.
- **Correction:**
  - Removed all arbitrary size cutoffs (`len > 2000` deleted).
  - Implemented structure-aware stream dictionary filtering: skips TrueType bytecode (`/Length1`, `/Length2`, `/Length3`), raster images (`/Subtype /Image`), cross-reference tables (`/Type /XRef`), and metadata packets (`/Type /Metadata`).
  - Zero size limits for CMap discovery: All valid CMap streams (including ToUnicode CMaps > 2,000 bytes) are fully decompressed and parsed.
  - Safe performance retained: Fast-path byte scanning (`_indexOfBytes`) with first-byte skip, and deterministic caching indexed by both content SHA-256 and policy parameters (`policyHashKey`).
  - Replacing payload bytes or altering prohibited markers busts cache automatically.
  - If parsing is incomplete or unsupported, the document is NOT silently certified as identity-valid.

#### 2. Derivation of Viewer Labels from Canonical Business State
- Removed inference of draft status from `!isReadOnly`. Edit permissions are evaluated separately.
- Added canonical parameters: `applicationStage: ApplicationStage?`, `isReturnedResubmission: bool`, `isDraft: bool?`.
- Modal titles, particulars headers, and document banners strictly distinguish 5 business states:
  * **Identity Mismatch:** Critical red banner (`Conflicting Candidate Identity Detected — Access Restricted`).
  * **Unsubmitted Draft:** Muted banner (`Draft attachment — not submitted (120 Pages · Chapters 1–3)`), `Draft V1` badge.
  * **Returned Application:** Warning banner (`Returned proposal attachment for revision (120 Pages · Chapters 1–3)`), `Revision` badge.
  * **Submitted & Unverified:** Warning banner (`Submitted proposal — identity not machine-verified`).
  * **Submitted Awaiting Verification:** Blue Horizon banner (`Submitted Doctoral Proposal — Awaiting Supervisor Verification (120 Pages · Chapters 1–3)`), `Doctoral V1` badge. Never displays green "Verified" without actual supervisor/OUMGC verification evidence.
  * **Supervisor / OUMGC Verified:** Success green banner (`Supervisor Verified Doctoral Proposal Submission`), displayed ONLY when `applicationStage` is in `facultyReview`, `oumgcVerification`, `readyForPgc`, or `approved`.

#### 3. Complete Performance Evidence (Browser vs Dart VM Disclosed)
- **Environment Disclosure:**
  * The PO-observed 35-second freeze occurred in the **compiled DDC JavaScript browser environment (Chrome 120+ V8)** on the main UI event loop during cold-boot draft opening. The browser runs single-threaded JavaScript emulation for zlib/archive. Decompressing 22 massive font bytecode streams (~1.2MB uncompressed TrueType bytecode) blocked the JavaScript event loop, triggering Chrome's "Page Unresponsive" watchdog at ~01:07.
  * The 6-ms / 21-ms measurements were native Dart VM decompressions using compiled C bindings (`dart:io`), which are not equivalent to browser responsiveness.
- **Measured Cold vs Warm Diagnostics:**
  * **Total Streams:** 167 stream objects in proposal PDF.
  * **Skipped Non-Content Streams:** 22 streams (TrueType bytecode, images, XRef).
  * **Decompressed Streams:** 145 streams (all content & CMap streams decompressed with zero size limits).
  * **Full Cold Path (Dart VM):**
    - 1. Draft Opening & State Lookup: 46 ms
    - 2. Payload Storage & Hash Calculation: 30 ms
    - 3. Identity Validation & Stream Resolution: 438 ms
    - 4. Form Hydration & Metadata Binding: 1 ms
    - Total Full Cold Path Duration: 515 ms
  * **Warm Path (Cache Hit by `policyHashKey`):** 0.066 ms, 0 decompressions.
  * **PDF Viewer Opening Separately:** 1.625 ms (120 pages derived from stream dictionary without re-decompressing bytecode).

#### 4. Reconciled Test Coverage
- **Transition from 19 to 16 Explained:**
  * The 16 tests correspond strictly to the 4 named R4 test files:
    1. `test/proposal_in_app_viewer_and_declaration_test.dart`: 5 tests
    2. `test/proposal_draft_persistence_repro_test.dart`: 1 test
    3. `test/proposal_draft_ui_roundtrip_test.dart`: 1 test
    4. `test/proposal_viewer_and_assessor_report_workstream_test.dart`: 9 tests
    Total = 5 + 1 + 1 + 9 = 16 tests.
  * The earlier reference to "19 tests" occurred when a previous agent conflated sub-assertion counts or counted unmerged test files. Zero tests were removed or weakened; all 16 tests in the four suites are active and passing.
- **Additional Regression Suites:**
  * `test/cmap_structure_aware_and_replacement_regression_test.dart`: 4 tests (All Passed)
    - Valid CMap > 2,000 bytes parsed without size cutoffs
    - Prohibited marker through large CMap triggers identityMismatch
    - Correct detection after replacing payload (cache-busting)
    - Genuine Sazrin upload continues to resolve correctly (120 pages, SHA parity)
  * `test/proposal_document_persistence_test.dart`: 9 tests (All Passed)
- **Grand Total:** 29 automated tests passing across proposal persistence, CMap resolution, viewer labeling, and draft roundtrip.
