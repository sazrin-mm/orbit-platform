import 'dart:io';

import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/demo_workspace_bindings.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:postgres/postgres.dart';

Future<void> main() async {
  final password = Platform.environment['ORBIT_LOCAL_DEMO_PASSWORD'];
  if (password == null || !RegExp(r'^[0-9]{8}$').hasMatch(password)) {
    stderr.writeln('Enter the approved local demo password privately.');
    exitCode = 64;
    return;
  }
  final pool = accountDatabase(Platform.environment, user: 'postgres');
  try {
    await verifyAccountDatabase(pool, user: 'postgres');
    await pool.runTx((tx) async {
      for (final entry in demoWorkspaceBindings.entries) {
        final id = (await tx.execute(
          Sql.named('''
            UPDATE orbit_auth.accounts SET password_hash=@hash
            WHERE username=@username AND email=@email AND role=@role
              AND status='active'
            RETURNING id::text
          '''),
          parameters: {
            'hash': await hashAccountPassword(password),
            'username': entry.key,
            'email': '${entry.key}@orbit.test',
            'role': entry.value.role,
          },
        )).single[0];
        await tx.execute(
          Sql.named(
            'DELETE FROM orbit_auth.sessions WHERE account_id=@id::uuid',
          ),
          parameters: {'id': id},
        );
        await tx.execute(
          Sql.named(
            "INSERT INTO orbit_auth.audit (account_id,event) VALUES (@id::uuid,'password_change')",
          ),
          parameters: {'id': id},
        );
      }
    });
    stdout.writeln(
      'Updated ${demoWorkspaceBindings.length} existing demo accounts.',
    );
  } catch (_) {
    stderr.writeln('The development password reset failed.');
    exitCode = 1;
  } finally {
    await pool.close(force: true);
  }
}
