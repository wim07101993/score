import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:score/storage/server_directory.dart';

void main() {
  late Directory app;
  final production = Uri.parse('https://score-api.example.com/');
  final dev = Uri.parse('http://localhost:7001');

  setUp(() async {
    app = await Directory.systemTemp.createTemp('server_directory_test');
    // Data kept before it was kept per server.
    await File(p.join(app.path, 'score.db')).writeAsString('kept');
  });

  tearDown(() => app.delete(recursive: true));

  test('an installed app keeps the data that is already there', () async {
    final directory = await serverDirectoryIn(
      app,
      production,
      mayClaimEarlierData: true,
    );

    expect(directory.path, app.path);
    expect(
      await File(p.join(app.path, 'server')).readAsString(),
      'https://score-api.example.com',
    );
  });

  test('and keeps it on every later start, release or debug', () async {
    await serverDirectoryIn(app, production, mayClaimEarlierData: true);

    expect(
      // A test is a debug build: it may not claim the earlier data.
      (await serverDirectoryIn(app, production)).path,
      app.path,
    );
  });

  test('another server gets a directory of its own', () async {
    await serverDirectoryIn(app, production, mayClaimEarlierData: true);

    final directory = await serverDirectoryIn(
      app,
      dev,
      mayClaimEarlierData: true,
    );

    expect(directory.path, p.join(app.path, 'servers', 'localhost_7001'));
    expect(await directory.exists(), isTrue);
    expect(await File(p.join(directory.path, 'score.db')).exists(), isFalse);
  });

  test(
    'a debug build does not claim the data that is already there',
    () async {
      // A test is a debug build: it may not claim the earlier data.
      final directory = await serverDirectoryIn(app, dev);

      expect(directory.path, p.join(app.path, 'servers', 'localhost_7001'));
      expect(await File(p.join(app.path, 'server')).exists(), isFalse);

      // So that the installed app, started afterwards, still finds its own.
      expect(
        (await serverDirectoryIn(
          app,
          production,
          mayClaimEarlierData: true,
        )).path,
        app.path,
      );
    },
  );
}
