# ORBIT supervision API foundation

This standalone package uses the read-only `orbit_supervision_read` login and
requires `orbit_supervision_dev`. Normal `--serve` exposes only `GET /health`.
The roster pilot is a separate package and database.

Set these variables in the API process environment using an approved local
secret launcher. Supply the password privately. Keep it out of command
arguments, shell history, URLs, files in the repository, and logs.

| Variable | Local value |
| --- | --- |
| `ORBIT_SUPERVISION_DB_HOST` | `127.0.0.1` |
| `ORBIT_SUPERVISION_DB_PORT` | `5432` |
| `ORBIT_SUPERVISION_DB_NAME` | `orbit_supervision_dev` |
| `ORBIT_SUPERVISION_DB_USER` | `orbit_supervision_read` |
| `ORBIT_SUPERVISION_DB_PASSWORD` | Supplied privately |
| `ORBIT_SUPERVISION_DB_SSLMODE` | `disable` for the existing isolated loopback setup using SCRAM, or `verify-full` when trusted server certificates are configured |

From this directory, run `dart pub get` to resolve dependencies and
`dart test` for offline decision tests. To check the real connection without
starting a listener, run `dart run bin/server.dart --check-db`.

To start the API manually, run `dart run bin/server.dart --serve`. It binds only
to `127.0.0.1:8082` after verifying the connected database and login. An occupied
port causes startup to fail. The health endpoint returns HTTP 200 when the
database responds with the expected identity and HTTP 503 when it is unavailable.
The endpoint does not return database names, usernames, or error diagnostics.

## Synthetic supervision

Apply `database/supervision_dev/seeds/001_synthetic_supervision.sql` as a
database administrator against `orbit_supervision_dev` only. The script does
not load workbook data or write to staging. Fixture references begin with
`SYN-ORB-`.

For manual local UAT, inject three distinct cryptographically random **64-digit
lowercase hexadecimal** tokens as `ORBIT_SYNTHETIC_TOKEN_A`,
`ORBIT_SYNTHETIC_TOKEN_B` and `ORBIT_SYNTHETIC_TOKEN_EMPTY`. Start the loopback
listener explicitly with `dart run bin/server.dart --serve-synthetic`. This
mode is for synthetic development data and provides no institutional identity.
Keep tokens out of source, logs and URLs.

For the Flutter candidate and monitoring screens, also supply distinct tokens
as `ORBIT_SYNTHETIC_TOKEN_CANDIDATE` and `ORBIT_SYNTHETIC_TOKEN_MONITOR`. They
authorise only the fixed synthetic candidate's own supervision at
`GET /api/v1/me/supervision` and the synthetic monitoring roster at
`GET /api/v1/staff/supervision`, respectively.

The separate synthetic supervision workspace is available in a **debug** build with
`--dart-define=ORBIT_SYNTHETIC_SUPERVISION=true`. Enter the matching token in the
workspace's hidden field. The app keeps it in memory for the current session.
For Flutter web, set `ORBIT_SYNTHETIC_WEB_ORIGIN=http://127.0.0.1:8079` on the
API process and use `flutter run -d chrome --web-hostname 127.0.0.1 --web-port 8079`
with the same debug flag. Use a free port and keep both origins consistent.

Send the token in the `Authorization: Bearer …` header. The synthetic endpoints
are `GET /api/v1/me`, `GET /api/v1/me/supervisees`, and
`GET /api/v1/me/supervisees/{id}`. The roster accepts an optional `limit`
(1–100, default 25) and an `after` candidature reference returned as
`nextAfter`. Totals apply to the entire authorised roster. An unassigned or
unknown candidature returns 404. An unavailable database returns 503.

To verify the real PostgreSQL queries without opening an HTTP listener, set
`ORBIT_RUN_SYNTHETIC_DB_TEST=1` in the test process along with the existing
database environment variables, then run
`dart test test/postgres_synthetic_test.dart`. The integration test uses
in-memory test tokens and does not need the manual UAT tokens.

## Local development accounts

For the original fixture-backed ORBIT application, set
`ORBIT_PERSONA_ACCOUNTS=true` on the loopback account API. Each login uses
the ID from `InstitutionConfig.availableProfiles` as its username. The
API verifies the reserved account marker and returns that exact ID;
Flutter uses the original persona with all of its existing capabilities.
Normal account registration cannot claim a fixture username or its
reserved email domain.

An authorized local operator can inject the existing PostgreSQL
administrator password privately in `ORBIT_AUTH_DB_PASSWORD`, choose a new
private temporary path for `ORBIT_PERSONA_CREDENTIAL_FILE`, and run:

```text
dart run bin/provision_fixture_personas.dart --provision
dart run bin/provision_fixture_personas.dart --reset <existing-persona-id>
```

Provisioning skips valid existing logins. Reset generates a fresh bcrypt
credential and revokes that persona's sessions. Give the private
credential to the intended local tester. Institutional recovery email
is not configured.

For a shared local fixture password, the operator can privately inject
`ORBIT_LOCAL_DEMO_PASSWORD` and run
`dart run bin/provision_fixture_personas.dart --reset-shared-local`.
This accepts an eight-digit value only for the 23 existing, verified fixture
accounts. It revokes their sessions, stores separately salted hashes, and
writes no credentials file. Registration and ordinary password changes
retain their existing password requirements.

The normal Flutter entry point opens backend sign-in. To launch the old
mock workspaces explicitly in a debug build, use
`--dart-define=ORBIT_MOCK_WORKSPACES=true`. The existing
`ORBIT_SYNTHETIC_SUPERVISION=true` debug path remains available.

Apply `database/supervision_dev/migrations/001_development_auth.sql` as the
database administrator only after provisioning the separate, loopback SCRAM
`orbit_auth_dev` login. Grant that login `CONNECT` only for the intended
database and enforce the other database denials in the server authentication
rules. The migration grants the application column-scoped access in
`orbit_auth`; it gives it no supervision or staging access.

Set the process-scoped `ORBIT_AUTH_DB_PASSWORD` privately for
`orbit_auth_dev`, and also supply the existing read-only supervision variables
above. Then run `dart run bin/auth_server.dart --serve-development-accounts`.
It binds only to `127.0.0.1:8083`. Start Flutter in debug mode at
`http://127.0.0.1:8079`, or set `ORBIT_AUTH_WEB_ORIGIN` on the API to the
exact alternate loopback origin. Local HTTP is for this isolated synthetic
environment only. Release Flutter builds cannot use this development service.

For the administrator-only seed, run `dart run bin/seed_development_accounts.dart`
with the administrator password injected privately as `ORBIT_AUTH_DB_PASSWORD`
for that process only. Set `ORBIT_DEMO_CREDENTIAL_FILE` to a new file directly
under the current user's private temporary directory. The one-time file
contains synthetic initial passwords. Move them into your password manager.
The seed checks the existing synthetic candidature and supervisor bindings.

Apply migration `005_registration_contact_and_category.sql` to the development
database before deploying the updated registration service. It preserves
existing account values and allows the new registration category and formats.

Use fictional registration details. Student, Staff, and Admin requests require
an `@oum.edu.my` address. External Applicant requests accept any valid email
domain. Registration accepts Malaysian mobile numbers and stores them in
`+60` format. Faculty and programme are optional self-reported selections.
All self-registrations receive the restricted member role. Admin requests
require separate approval. The service does not verify email ownership or send
email. The development administrator assigns demo roles through the seed, which
writes audit records.

Sessions are opaque bearer values kept in Flutter memory; PostgreSQL holds
only their digests. Remember Me extends session validity from 2 to 24 hours.
Closing the browser or app still requires signing in again. Signing out
revokes the session; changing the password revokes all sessions.

## Doctoral workbook import

The operator-only command verifies the workbook SHA-256 before opening a
database connection. From this package, run:

```powershell
dart run bin/import_doctoral_workbook.dart --inspect 'C:/Users/OUM/Downloads/DOCTORATE MASTER DATABASE_STARTING 252.xlsx'
```

Inspection reports sheet totals only. To apply an approved import, the database
operator first applies migration `003_doctoral_workbook_import.sql` to
`orbit_supervision_dev`, injects `ORBIT_DOCTORAL_IMPORT_DB_PASSWORD` privately
for the import process, and uses `--apply`. The workbook stays read-only.
PostgreSQL stores source filename, hash, sheet, row, selected source values
and error columns. A committed hash is skipped on rerun. A failed transaction
leaves no partial import.

An administrator can use `--reconcile` with the same verified workbook to
rerun the deterministic checks against a committed import after an importer
fix. This leaves the original source rows and review history in place.

The private `orbit_doctoral` schema has no grants to the current application
roles. The original supervision schema and pilot therefore retain their
existing access. The source row data includes personal information and must
stay private.

Candidates require an exact matric identifier and consistent identity fields.
Candidatures require an exact doctoral programme and faculty match and a stated
intake. Repeated matric, programme and intake combinations are retained for
review because the workbook has no separate stable candidature ID for those
rows. Recorded progress and stage remain source observations.

The confirmed workbook's appointment and staff tabs contain names and emails
but lack a usable official staff or verified external ID column. The import
retains their selected evidence and leaves those relationships unresolved.
An approved review must attach a verified identifier and confirmed source
appointment reference before adding a relationship to the operational tables.
A Programme Director assignment additionally requires approved programme scope.
The operator records review evidence and disposition in `exception_reviews`;
an approval reference never implies acceptance, effective dates or active state.
No login or profile access is granted by import.

### Verified doctoral workspaces

Migration `004_doctoral_workspace_access.sql` adds verified account links
and a session-scoped read function. It inserts no links and grants no
additional access. After approval, give `orbit_auth_dev` schema USAGE
and EXECUTE on `orbit_doctoral.read_workspace(text)` only. Keep the
private tables inaccessible to the application role.

Set `ORBIT_DOCTORAL_READS=true` on the local account API only after the
function grant is approved. Build Flutter in debug mode with
`--dart-define=ORBIT_DOCTORAL_WORKSPACES=true` to use that separate data mode.
A successful login can
open a verified workspace only if the session resolves to a reviewed
candidate or academic link. The existing mock flags remain available on
a separate debug run.
A missing link or unavailable API blocks entry to
the verified workspace.

The portal and academic workspaces are read-only in this mode. The
workbook's identity, candidature and role evidence is never changed by
profile controls. Test the database function with
`database/supervision_dev/tests/doctoral_workspace_smoke.sql`; its
fictional rows and temporary links roll back.
