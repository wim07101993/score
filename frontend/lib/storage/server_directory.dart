import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The directory this device keeps what it holds of the server at [server]
/// in: its database, the scores' documents, the covers and the posters.
///
/// One directory per server, because what is kept is a copy of what is on
/// one: a debug run against a server on this machine, kept in the same place
/// as the installed app keeps production's, put the scores of one in the
/// other's list, and sent what was owed to one to the other. (On the web each
/// site keeps its own data already, and a dev run is on a site of its own.)
///
/// The data that was kept before it was kept per server stays where it is, in
/// the app's directory itself, for the server that was already using it, so
/// that nothing has to be fetched again or moved. Which server that is, is
/// written down in that directory the first time an installed app — a release
/// build, which is what production is reached with — opens it. A debug build
/// never claims it: on a developer's machine the data there is the installed
/// app's. Every other server gets a directory of its own under `servers`.
Future<Directory> serverDirectory(Uri server) =>
    // Not async: everything opening its storage at start-up asks at once, and
    // only one of them is to find out, and if need be claim, the directory.
    _opened[server] ??= getApplicationSupportDirectory().then(
      (appDirectory) => serverDirectoryIn(appDirectory, server),
    );

final Map<Uri, Future<Directory>> _opened = {};

/// [serverDirectory], in [appDirectory] rather than the app's own, and with
/// whether the data kept before it was kept per server may be claimed for
/// [server] said rather than taken from the build.
Future<Directory> serverDirectoryIn(
  Directory appDirectory,
  Uri server, {
  bool mayClaimEarlierData = kReleaseMode,
}) async {
  final name = server.toString().replaceFirst(RegExp(r'/+$'), '');
  final claim = File(p.join(appDirectory.path, 'server'));
  final claimedBy = await claim.exists()
      ? (await claim.readAsString()).trim()
      : null;
  if (claimedBy == name) {
    return appDirectory;
  }
  if (claimedBy == null && mayClaimEarlierData) {
    await appDirectory.create(recursive: true);
    await claim.writeAsString(name);
    return appDirectory;
  }
  final directory = Directory(
    p.join(
      appDirectory.path,
      'servers',
      name
          .replaceFirst(RegExp('^[a-z]+://'), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9.\-]+'), '_'),
    ),
  );
  await directory.create(recursive: true);
  return directory;
}
