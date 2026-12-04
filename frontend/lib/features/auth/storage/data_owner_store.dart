import 'package:score/storage/key_value_store.dart';

class DataOwnerStore({
  required super.database,
}) extends KeyValueStore {
  this : super(name: 'settings');

  static const _ownerKey = 'data_owner';

  Future<String?> owner() => read(_ownerKey);

  Future<void> keepOwner(String? subject) => write(_ownerKey, subject);
}
