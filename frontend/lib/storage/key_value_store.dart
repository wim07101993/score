import 'package:sembast/sembast.dart';

class KeyValueStore({
  required final Database database,

  required final String name,
}) {
  late final _values = StoreRef<String, String>(name);

  Future<String?> read(String key) => _values.record(key).get(database);

  Future<void> write(String key, String? value) async {
    if (value == null) {
      await _values.record(key).delete(database);
      return;
    }
    await _values.record(key).put(database, value);
  }

  Stream<String?> watch(String key) =>
      _values.record(key).onSnapshot(database).map((record) => record?.value);
}
