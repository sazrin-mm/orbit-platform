# ORBIT local roster pilot

This pilot uses the PostgreSQL `orbit_dev` database. Run
`database/migrations/001_supervisor_roster.sql` and
`database/seeds/supervisor_roster_uat.sql` once in pgAdmin before starting the
server. If the migration is already applied, run only the seed if it is pending.

From the repository root in PowerShell:

```powershell
Set-Location backend
dart pub get
dart run bin/roster.dart
```

Enter the local PostgreSQL password at the prompt. The database login defaults
to `postgres`. Set `ORBIT_DB_USER` before launching to use a different local
database login with the required table permissions.

Open [the local pilot](http://127.0.0.1:8081). The server terminal displays
separate, temporary sign-in keys for the admin and the four UAT supervisors.
Enter a key in the browser to open that account's workspace. Keep the keys in
the local terminal. They change each time the pilot server starts.

Verify the baseline rosters first: Hamzah 4, Noraini 2, David 0, Faridah 0.
Then sign in as the pilot admin, save a Co-Supervisor appointment for David and
Chong using a test approval reference, and sign in as David to verify the
count is 1 and Chong appears. Attempting to save the same active appointment
again should display a conflict.

To expose a link from the Flutter **Supervision** screen, include
`--dart-define=ORBIT_LOCAL_ROSTER_PILOT=true` when launching a new local Flutter
web run. The server is loopback-only and the keys are for local UAT.
