import 'package:score/storage/key_value_store.dart';

class SettingsStore({
  required super.database,
}) extends KeyValueStore {
  this : super(name: 'settings');
}
