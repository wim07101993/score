import 'package:sembast/sembast.dart';

class LogsStore({
  required final Database database,
}) {
  final _logs = intMapStoreFactory.store('logs');

  Future<void> write(Map<String, Object?> record) =>
      _logs.add(database, record);

  Future<List<Map<String, Object?>>> readAll() async {
    final records = await _logs.find(
      database,
      finder: Finder(sortOrders: [SortOrder(Field.key)]),
    );
    return records.map((record) => record.value).toList(growable: false);
  }

  Future<void> keepLast(int count) async {
    final keys = await _logs.findKeys(
      database,
      finder: Finder(sortOrders: [SortOrder(Field.key, false)], offset: count),
    );
    await _logs.records(keys).delete(database);
  }
}
