# dart_melty_soundfont

A copy of [dart_melty_soundfont](https://pub.dev/packages/dart_melty_soundfont)
2.0.0 by Charles Weinberger, which is a port of
[MeltySynth](https://github.com/sinshu/meltysynth) by Nobuaki Tanaka. Both are
under the MIT licence, in [LICENSE](LICENSE).

What is different here:

- It does not read files, as `dart:io` does not exist in a browser.
- A sound font is read without copying it first: the recordings are most of the
  memory playing takes.
- What plays MIDI files is left out, as the app plays scores.
- Soft notes keep their reverb. It was left out below a level that is only right
  for the notes themselves.
