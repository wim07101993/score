import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

Future<Database> openDatabase(String name) async {
  final directory = await getApplicationSupportDirectory();
  return await databaseFactoryIo.openDatabase(
    p.join(directory.path, '$name.db'),
  );
}
