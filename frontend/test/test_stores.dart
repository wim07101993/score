import 'package:score/features/collections/storage/collection_covers.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/observability/storage/logs_store.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/storage/score_snapshots.dart';
import 'package:score/features/sets/storage/set_posters.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/features/sync/storage/sync_dates_store.dart';
import 'package:score/storage/databases.dart';

class Stores._({
  required final Databases databases,
}) {
  static Future<Stores> inMemory() async =>
      Stores._(databases: await Databases.inMemory());

  late final scores = ScoresDatabase(client: databases.data);
  late final documents = InMemoryScoreDocuments();
  late final sets = SetsDatabase(client: databases.data);
  late final snapshots = ScoreSnapshots(documents: InMemoryScoreDocuments());
  late final posters = InMemorySetPosters();
  late final collections = CollectionsDatabase(client: databases.data);
  late final covers = InMemoryCollectionCovers();
  late final syncDates = SyncDatesStore(client: databases.data);
  late final settings = SettingsStore(database: databases.data);
  late final logs = LogsStore(database: databases.data);
}
