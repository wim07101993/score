import 'package:path/path.dart' as p;
import 'package:score/storage/server_directory.dart';
import 'package:sembast/sembast_io.dart';

Future<Database> openDatabase(String name, {required Uri server}) async {
  final directory = await serverDirectory(server);
  return await databaseFactoryIo.openDatabase(
    p.join(directory.path, '$name.db'),
  );
}
