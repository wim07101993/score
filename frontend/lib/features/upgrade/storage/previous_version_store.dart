import 'package:sembast/sembast.dart';

class PreviousVersionStore({
  required final Database data,
  required final Future<Database> Function() openDocuments,
}) {
  final _settings = StoreRef<String, String>('settings');
  final _documents = StoreRef<String, String>('musicxml');

  Future<List<Map<String, Object?>>> records(String storeName) async {
    final found = await stringMapStoreFactory.store(storeName).find(data);
    return found.map((record) => record.value).toList(growable: false);
  }

  Future<void> putRecord(
    String storeName,
    String id,
    Map<String, Object?> json,
  ) => stringMapStoreFactory.store(storeName).record(id).put(data, json);

  Future<void> removeRecord(String storeName, String id) =>
      stringMapStoreFactory.store(storeName).record(id).delete(data);

  Future<String?> setting(String key) => _settings.record(key).get(data);

  Future<void> keepSetting(String key, String? value) async {
    if (value == null) {
      await _settings.record(key).delete(data);
      return;
    }
    await _settings.record(key).put(data, value);
  }

  Future<Map<String, String>> documents() async {
    final found = await _documents.find(await openDocuments());
    return Map.fromEntries(
      found.map((record) => MapEntry(record.key, record.value)),
    );
  }
}
