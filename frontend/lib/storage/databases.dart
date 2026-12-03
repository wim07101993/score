import 'package:score/storage/database_factory_io.dart'
    if (dart.library.js_interop) 'package:score/storage/database_factory_web.dart';
import 'package:sembast/sembast_memory.dart';

class Databases._({
  required final Database data,
}) {
  static Future<Databases> open() async =>
      Databases._(data: await openDatabase('score'));

  static Future<Databases> inMemory() async => Databases._(
    data: await newDatabaseFactoryMemory().openDatabase('score'),
  );
}
