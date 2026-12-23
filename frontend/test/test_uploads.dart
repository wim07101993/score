import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_api.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_file.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';

import 'test_api.dart';

/// A server to upload to, which takes a score unless its title is in
/// [refused], and keeps every write it was sent.
class TestScoresApi() extends ScoresApi {
  this : super(clientFactory: testClientFactory());

  final Set<String> refused = {};

  /// While set, every upload waits for it.
  Completer<void>? gate;

  final List<(String scoreId, String musicXml)> puts = [];

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Score>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (changed: const <Score>[], deleted: const <DeletedEntity>[]);

  @override
  Future<Score?> getScore(String scoreId) async => null;

  @override
  Future<String?> getScoreMusicXml(String scoreId) async => null;

  @override
  Future<void> putScore(String scoreId, String musicXml) async {
    await gate?.future;
    puts.add((scoreId, musicXml));
    if (refused.any(musicXml.contains)) {
      throw ApiException(
        message: '500: the disk is full',
        statusCode: 500,
        problem: null,
      );
    }
  }
}

/// A server that keeps collections, and refuses to make one while
/// [refusesCollections].
class TestCollectionsApi() extends CollectionsApi {
  this : super(clientFactory: testClientFactory());

  bool refusesCollections = false;

  final Map<String, Collection> collections = {};

  @override
  Future<bool> canBeReached() async => true;

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async => (
    changed: collections.values.toList(growable: false),
    deleted: const <DeletedEntity>[],
  );

  @override
  Future<Collection?> getCollection(String collectionId) async =>
      collections[collectionId];

  @override
  Future<Collection> putCollection(
    String collectionId,
    Map<String, Object?> writeCollection,
  ) async {
    if (refusesCollections) {
      throw ApiException.fromSendError(error: 'offline');
    }
    return collections[collectionId] = Collection(
      id: collectionId,
      title: writeCollection['title']! as String,
      description: writeCollection['description']! as String,
      entries: collections[collectionId]?.entries ?? const [],
      sharedWith: const [],
      isOwner: true,
      canEdit: true,
      lastChangedAt: DateTime.utc(2026, 12),
    );
  }

  @override
  Future<CollectionEntry> putEntry(
    String collectionId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    final collection = collections[collectionId]!;
    final entry = CollectionEntry(
      id: entryId,
      scoreId: writeEntry['score_id']! as String,
    );
    collections[collectionId] = collection.copyWith(
      entries: [...collection.entries, entry],
    );
    return entry;
  }
}

/// Picking always picks [files].
class TestPickMusicXmlFiles(final List<PickedMusicXmlFile> files)
    extends PickMusicXmlFiles {
  this : super(monitor: null);

  @override
  Future<List<PickedMusicXmlFile>> action(_) async => files;
}

/// Picking the one file that replaces a score always picks [musicXml].
class TestPickMusicXmlFile(final String? musicXml) extends PickMusicXmlFile {
  this : super(monitor: null);

  @override
  Future<String?> action(_) async => musicXml;
}

/// A score called [title], by [composer] when there is one.
String scoreMusicXml({required String title, String? composer}) =>
    '''
<score-partwise version="4.0">
  <work><work-title>$title</work-title></work>
  ${composer == null ? '' : '<identification><creator type="composer">$composer</creator></identification>'}
  <part-list>
    <score-part id="P1"><part-name>Piano</part-name></score-part>
  </part-list>
  <part id="P1"><measure number="1"/></part>
</score-partwise>
''';

/// A score called [title], in a file called [name].
PickedMusicXmlFile scoreFile(
  String name, {
  required String title,
  String? composer,
  String? path,
}) => PickedMusicXmlFile(
  name: name,
  path: path,
  read: () async => scoreMusicXml(title: title, composer: composer),
);

/// A file that is not a score at all.
PickedMusicXmlFile notAScoreFile(String name) =>
    PickedMusicXmlFile(name: name, read: () async => '<html></html>');

extension TestUploadsGetItExtensions on GetIt {
  /// Uploads go to [scores] and [collections], from [files]; a score is
  /// replaced with [replacement].
  ///
  /// Called again, the next pick picks the new [files], and the servers are
  /// left as they were unless they are given again.
  void uploadForTesting({
    required List<PickedMusicXmlFile> files,
    TestScoresApi? scores,
    TestCollectionsApi? collections,
    String? replacement,
  }) {
    unregister<PickMusicXmlFiles>();
    registerFactory<PickMusicXmlFiles>(() => TestPickMusicXmlFiles(files));
    unregister<PickMusicXmlFile>();
    registerFactory<PickMusicXmlFile>(
      () => TestPickMusicXmlFile(replacement),
    );
    if (scores != null) {
      unregister<ScoresApi>();
      registerSingleton<ScoresApi>(scores);
    }
    if (collections != null) {
      unregister<CollectionsApi>();
      registerSingleton<CollectionsApi>(collections);
    }
  }
}
