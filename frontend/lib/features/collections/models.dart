library;

class const PieceWithoutAScoreException() implements Exception {
  @override
  String toString() => 'A piece of a collection has to be a score.';
}
