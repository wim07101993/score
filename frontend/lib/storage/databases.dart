import 'package:score/storage/database_factory_io.dart'
    if (dart.library.js_interop) 'package:score/storage/database_factory_web.dart';
import 'package:sembast/sembast_memory.dart';

class Databases._({
  required final Database data,
  required final Future<Database> Function() openPreviousDocuments,
}) {
  static Future<Databases> open({required Uri server}) async => Databases._(
    data: await openDatabase('score', server: server),
    openPreviousDocuments: () =>
        openDatabase('score_documents', server: server),
  );

  static Future<Databases> inMemory() async {
    final factory = newDatabaseFactoryMemory();
    return Databases._(
      data: await factory.openDatabase('score'),
      openPreviousDocuments: () => factory.openDatabase('score_documents'),
    );
  }
}
