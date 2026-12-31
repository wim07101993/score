import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/capo.dart';

void main() {
  test('a transposition up is a capo on that fret', () {
    expect(capoFretForTransposition(1), 1);
    expect(capoFretForTransposition(11), 11);
  });

  test('a transposition down is reached from the octave below', () {
    expect(capoFretForTransposition(-3), 9);
    expect(capoFretForTransposition(-11), 1);
  });

  test('the written key and a whole octave need no capo', () {
    expect(capoFretForTransposition(0), isNull);
    expect(capoFretForTransposition(12), isNull);
    expect(capoFretForTransposition(-12), isNull);
  });
}
