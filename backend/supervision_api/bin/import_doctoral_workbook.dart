import 'dart:convert';
import 'dart:io';

import 'package:orbit_supervision_api/src/account_database.dart';
import 'package:orbit_supervision_api/src/doctoral_import.dart';
import 'package:orbit_supervision_api/src/doctoral_workbook.dart';
import 'package:postgres/postgres.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2 ||
      !const {'--inspect', '--apply', '--reconcile'}.contains(args.first)) {
    stderr.writeln(
      'Use --inspect, --apply or --reconcile followed by the workbook path.',
    );
    exitCode = 64;
    return;
  }
  Pool<void>? database;
  try {
    final rows = readDoctoralWorkbook(await File(args[1]).readAsBytes());
    if (args.first == '--inspect') {
      final counts = <String, int>{};
      for (final row in rows) {
        counts.update(row.sheet, (count) => count + 1, ifAbsent: () => 1);
      }
      stdout.writeln(
        jsonEncode({'sourceRows': counts, 'databaseAccessed': false}),
      );
      return;
    }
    database = accountDatabase({
      'ORBIT_AUTH_DB_PASSWORD':
          Platform.environment['ORBIT_DOCTORAL_IMPORT_DB_PASSWORD'] ?? '',
    }, user: 'postgres');
    stdout.writeln(
      jsonEncode(
        await importDoctoralWorkbook(
          database,
          rows,
          reconcileExisting: args.first == '--reconcile',
        ),
      ),
    );
  } on ServerException catch (error) {
    stderr.writeln(
      'Doctoral import stopped. PostgreSQL SQLSTATE: ${error.code}.',
    );
    exitCode = 1;
  } catch (_) {
    stderr.writeln(
      'Doctoral import stopped. Check the workbook hash, schema and import settings.',
    );
    exitCode = 1;
  } finally {
    await database?.close(force: true);
  }
}
