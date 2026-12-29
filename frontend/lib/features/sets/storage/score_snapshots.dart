import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:score/features/scores/storage/score_documents.dart';

/// The music of the sets on this device, as each set plays it.
///
/// A document is kept by its digest, which is what an entry of a set knows it
/// by. Two entries that play the same version of a score share one.
class const ScoreSnapshots({
  required final ScoreDocuments documents,
}) {
  static Future<ScoreSnapshots> open() async => ScoreSnapshots(
    documents: await ScoreDocuments.open(folder: 'score_snapshots'),
  );

  static String digestOf(String musicXml) =>
      '${sha256.convert(utf8.encode(musicXml))}';

  Future<String?> read(String digest) => documents.read(digest);

  Future<void> write(String musicXml) =>
      documents.write(digestOf(musicXml), musicXml);

  Future<void> remove(String digest) => documents.remove(digest);

  Future<List<String>> digests() => documents.ids();
}
