/// The fret a capo goes on for a guitarist who keeps playing the chords as
/// they are written to sound in the transposed key, or null where that takes
/// no capo.
///
/// A capo only ever raises the pitch, so a transposition down is reached from
/// the octave below: three semitones lower is a capo on the ninth fret. A
/// whole octave is the same chords again, and needs none.
int? capoFretForTransposition(int semitones) {
  final fret = semitones % 12;
  return fret == 0 ? null : fret;
}
