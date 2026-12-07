import 'dart:io';

import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/development_accounts.dart';
import 'package:orbit_supervision_api/src/fixture_personas.dart';
import 'package:postgres/postgres.dart';

Future<void> main(List<String> args) async {
  final shared = args.length == 1 && args.single == '--reset-shared-local';
  final singleReset = args.length == 2 && args.first == '--reset';
  final resetting = shared || singleReset;
  if (!(args.length == 1 && args.first == '--provision') &&
      !shared &&
      !(singleReset && fixturePersonaIds.contains(args.last))) {
    stderr.writeln(
      'Use --provision, --reset <existing persona ID>, or --reset-shared-local.',
    );
    exitCode = 64;
    return;
  }
  final path = Platform.environment['ORBIT_PERSONA_CREDENTIAL_FILE'];
  final sharedPassword = Platform.environment['ORBIT_LOCAL_DEMO_PASSWORD'];
  if (shared &&
      (sharedPassword == null ||
          !RegExp(r'^[0-9]{8}$').hasMatch(sharedPassword))) {
    stderr.writeln('Enter the eight-digit local fixture password privately.');
    exitCode = 64;
    return;
  }
  if (!shared && path == null) {
    stderr.writeln('Specify a new private ORBIT_PERSONA_CREDENTIAL_FILE.');
    exitCode = 64;
    return;
  }
  final file = shared ? null : File(path!);
  if (file != null &&
      (file.parent.resolveSymbolicLinksSync() !=
              Directory.systemTemp.resolveSymbolicLinksSync() ||
          await file.exists())) {
    stderr.writeln(
      'Use a new file directly in your private temporary directory.',
    );
    exitCode = 64;
    return;
  }
  final pool = accountDatabase(Platform.environment, user: 'postgres');
  try {
    await verifyAccountDatabase(pool, user: 'postgres');
    final credentials = StringBuffer(
      'ORBIT existing development personas\nusername\tpassword\n',
    );
    final ids = singleReset ? {args.last} : fixturePersonaIds;
    final written = await pool.runTx((tx) async {
      var count = 0;
      for (final id in ids) {
        final existing = (await tx.execute(
          Sql.named(
            'SELECT id::text,email,role,status,verified_identifier FROM orbit_auth.accounts WHERE username=@id FOR UPDATE',
          ),
          parameters: {'id': id},
        )).singleOrNull;
        if (existing != null &&
            (!isFixtureAccount(
                  id,
                  existing[1] as String,
                  existing[2] as String,
                  existing[4] as String?,
                ) ||
                existing[3] != 'active')) {
          throw const FormatException(
            'An existing account is not an active fixture account.',
          );
        }
        if (existing != null && !resetting) continue;
        if (existing == null && resetting) {
          throw const FormatException(
            'Provision the persona before resetting it.',
          );
        }
        final password = shared ? sharedPassword! : newSessionSecret();
        final hash = await hashAccountPassword(password);
        final Object? accountId;
        if (existing == null) {
          accountId = (await tx.execute(
            Sql.named('''
              INSERT INTO orbit_auth.accounts
                (full_name,display_name,username,email,password_hash,contact,category,verified_identifier)
              VALUES (@id,@id,@id,@email,@hash,'+12025550100','general',@verified)
              RETURNING id::text
              '''),
            parameters: {
              'id': id,
              'email': fixtureAccountEmail(id),
              'hash': hash,
              'verified': fixtureVerifiedIdentifier(id),
            },
          )).single[0];
        } else {
          accountId = existing[0];
          await tx.execute(
            Sql.named(
              'UPDATE orbit_auth.accounts SET password_hash=@hash WHERE id=@id::uuid',
            ),
            parameters: {'id': accountId, 'hash': hash},
          );
          await tx.execute(
            Sql.named(
              'DELETE FROM orbit_auth.sessions WHERE account_id=@id::uuid',
            ),
            parameters: {'id': accountId},
          );
        }
        await tx.execute(
          Sql.named(
            'INSERT INTO orbit_auth.audit (account_id,event) VALUES (@id::uuid,@event)',
          ),
          parameters: {
            'id': accountId,
            'event': resetting ? 'password_change' : 'demo_role_assigned',
          },
        );
        if (file != null) credentials.writeln('$id\t$password');
        count++;
      }
      if (file != null && count > 0) {
        await file.create(exclusive: true);
        await file.writeAsString(credentials.toString(), flush: true);
      }
      return count;
    });
    stdout.writeln(
      'Development persona credentials created or reset: $written.',
    );
  } catch (_) {
    stderr.writeln('Development persona provisioning stopped.');
    exitCode = 1;
  } finally {
    await pool.close(force: true);
  }
}
