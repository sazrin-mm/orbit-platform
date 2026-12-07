import 'dart:io';
import 'dart:math';

import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:postgres/postgres.dart';

Future<void> main(List<String> args) async {
  final named = args.length == 1 && args.single == '--named-demo-accounts';
  if (args.isNotEmpty && !named) {
    stderr.writeln('Unknown demo seed mode.');
    exitCode = 64;
    return;
  }
  final path = Platform.environment['ORBIT_DEMO_CREDENTIAL_FILE'];
  if (path == null) {
    stderr.writeln(
      'Set ORBIT_DEMO_CREDENTIAL_FILE to a new file in your private user directory.',
    );
    exitCode = 64;
    return;
  }
  final file = File(path);
  final temp = Directory.systemTemp.resolveSymbolicLinksSync();
  if (!file.absolute.path.startsWith('$temp${Platform.pathSeparator}') ||
      file.parent.resolveSymbolicLinksSync() != temp ||
      await file.exists()) {
    stderr.writeln(
      'Choose a new credentials file directly in the private temporary directory.',
    );
    exitCode = 64;
    return;
  }
  final pool = accountDatabase(Platform.environment, user: 'postgres');
  try {
    await verifyAccountDatabase(pool, user: 'postgres');
    final bound = (await pool.execute("""
      SELECT EXISTS (
        SELECT FROM orbit.candidates d
        JOIN orbit.candidatures c ON c.candidate_id=d.id
        JOIN orbit.programmes p ON p.id=c.programme_id
        WHERE d.candidate_number='SYN-ORB-CAND-02'
          AND c.candidature_reference='SYN-ORB-CANDIDATURE-02'
          AND p.qualification_level=6 AND p.code='SYN-ORB-PHD'
      ), EXISTS (
        SELECT FROM orbit.academics
        WHERE academic_reference='SYN-ORB-SUP-A'
          AND full_name LIKE 'Synthetic Supervisor %'
      )
      """)).single;
    if (bound[0] != true || bound[1] != true) {
      throw const FormatException(
        'Synthetic supervision bindings are missing.',
      );
    }
    final original = [
      ('admin', 'Demo Administration', 'staff', null, null, 'active'),
      (
        'student',
        'Demo Doctoral Candidate',
        'student',
        'SYN-ORB-CAND-02',
        'SYN-ORB-CAND-02',
        'active',
      ),
      (
        'supervisor',
        'Demo Research Supervisor',
        'staff',
        'SYN-ORB-SUP-A',
        'SYN-ORB-SUP-A',
        'active',
      ),
      ('pd', 'Demo Programme Director', 'staff', null, null, 'active'),
      ('assessor', 'Demo Assessor', 'external', null, null, 'active'),
      ('examiner', 'Demo Examiner', 'external', null, null, 'active'),
      ('dean', 'Demo Dean', 'staff', null, null, 'active'),
      ('pending', 'Demo Pending Applicant', 'external', null, null, 'pending'),
      ('disabled', 'Demo Disabled Account', 'general', null, null, 'disabled'),
    ];
    final extra = [
      ('admin', 'Avery', 'staff', null, 'active'),
      ('admin', 'Blair', 'staff', null, 'active'),
      ('student', 'Casey', 'student', 'SYN-ORB-CAND-01', 'active'),
      ('student', 'Drew', 'student', 'SYN-ORB-CAND-03', 'active'),
      ('supervisor', 'Emery', 'staff', 'SYN-ORB-SUP-B', 'active'),
      ('supervisor', 'Finley', 'staff', 'SYN-ORB-SUP-EMPTY', 'active'),
      ('pd', 'Gray', 'staff', null, 'active'),
      ('pd', 'Harper', 'staff', null, 'active'),
      ('assessor', 'Indigo', 'external', null, 'active'),
      ('assessor', 'Jules', 'external', null, 'active'),
      ('examiner', 'Kai', 'external', null, 'active'),
      ('examiner', 'Lane', 'external', null, 'active'),
      ('dean', 'Morgan', 'staff', null, 'active'),
      ('dean', 'Noel', 'staff', null, 'active'),
      ('pending', 'Oakley', 'external', null, 'pending'),
      ('pending', 'Parker', 'external', null, 'pending'),
      ('disabled', 'Quinn', 'general', null, 'disabled'),
      ('disabled', 'Reese', 'general', null, 'disabled'),
    ];
    final accounts = named
        ? [
            for (final (kind, name, category, reference, status) in extra)
              (kind, name, category, reference, reference, status),
          ]
        : original;
    final random = Random.secure();
    final credentials = StringBuffer(
      'ORBIT development only\nusername\tpassword\n',
    );
    await pool.runTx((tx) async {
      for (var index = 0; index < accounts.length; index++) {
        final (kind, name, category, verified, reference, status) =
            accounts[index];
        if (named && reference != null) {
          final binding = (await tx.execute(
            Sql.named(
              kind == 'student'
                  ? "SELECT EXISTS (SELECT FROM orbit.candidates d JOIN orbit.candidatures c ON c.candidate_id=d.id JOIN orbit.programmes p ON p.id=c.programme_id WHERE d.candidate_number=@reference AND p.code='SYN-ORB-PHD' AND p.qualification_level=6)"
                  : "SELECT EXISTS (SELECT FROM orbit.academics WHERE academic_reference=@reference AND full_name LIKE 'Synthetic Supervisor %')",
            ),
            parameters: {'reference': reference},
          )).single;
          if (binding[0] != true) {
            throw const FormatException(
              'Expected synthetic binding is missing.',
            );
          }
        }
        final username = named
            ? 'demo_${kind}_${name.toLowerCase()}'
            : 'demo_$kind';
        final password = named
            ? '$name-Orbit-${100000 + random.nextInt(900000)}'
            : newSessionSecret();
        final row = (await tx.execute(
          Sql.named(
            'INSERT INTO orbit_auth.accounts '
            '(full_name,display_name,email,username,password_hash,contact,category,verified_identifier,supervision_reference,role,status) '
            'VALUES (@name,@name,@email,@username,@hash,@contact,@category,@verified,@reference,@role,@status) RETURNING id::text',
          ),
          parameters: {
            'name': named ? '$name Demo' : name,
            'email': '$username@orbit.test',
            'username': username,
            'hash': await hashAccountPassword(password),
            'contact': '+120255501${index + (named ? 30 : 10)}',
            'category': category,
            'verified': verified,
            'reference': reference,
            'role': status == 'active' ? kind : 'member',
            'status': status,
          },
        )).single;
        await tx.execute(
          Sql.named(
            "INSERT INTO orbit_auth.audit (account_id,event) VALUES (@id::uuid,'demo_role_assigned')",
          ),
          parameters: {'id': row[0]},
        );
        credentials.writeln('$username\t$password');
      }
      await file.create(exclusive: true);
      await file.writeAsString(credentials.toString(), flush: true);
    });
    stdout.writeln(
      'Synthetic demo accounts created. Initial credentials are in the designated private file.',
    );
  } on Exception {
    stderr.writeln(
      'Demo provisioning failed. No further operations were attempted.',
    );
    exitCode = 1;
  } finally {
    await pool.close(force: true);
  }
}
