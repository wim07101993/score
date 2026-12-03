library;

class const ScoreAlreadyInCollectionException({
  required final String scoreId,

  required final String entryId,
}) implements Exception {
  @override
  String toString() =>
      "Score '$scoreId' is already in this collection, as entry '$entryId'.";
}

class const PieceWithoutAScoreException() implements Exception {
  @override
  String toString() => 'A piece of a collection has to be a score.';
}
