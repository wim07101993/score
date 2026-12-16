import 'package:path/path.dart' as p;
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';

/// The title a collection uploaded from [files] is offered under, for the
/// player to keep or change before anything is uploaded.
///
/// A book exported piece by piece is usually exported as files that all start
/// with its name — `Real Book - 001 Autumn Leaves.mxl`, `Real Book - 002 …` —
/// so what the names have in common is asked first, cut back to the last whole
/// word and without the dashes and numbering it ends in. When the names have
/// nothing in common, the folder they were picked from is the next best guess,
/// where the platform says which that is; a desktop does, a browser and a phone
/// do not. The folder comes second because files picked out of `Downloads` are
/// not a book called Downloads.
///
/// Nothing at all is a fine answer: the player types one, or the collection is
/// untitled, which it can be.
String suggestedCollectionTitle(List<PickedMusicXmlFile> files) {
  final names = files.map((file) => p.basenameWithoutExtension(file.name));
  final shortest = names.fold<String?>(
    null,
    (shortest, name) =>
        shortest == null || name.length < shortest.length ? name : shortest,
  );
  if (shortest != null) {
    var length = 0;
    while (length < shortest.length &&
        names.every((name) => name[length] == shortest[length])) {
      length++;
    }
    var common = shortest.substring(0, length);
    // A name cut off half way through a word or a number loses that word or
    // number: `Real Book A` of `…Autumn` and `…All of me`, `Real Book 00` of
    // `…001` and `…002`. Where letters meet digits is a place a word ends,
    // so `Book1` and `Book2` are still `Book`.
    for (final run in [_trailingLetters, _trailingDigits]) {
      final cut = run.firstMatch(common);
      if (cut != null &&
          names.any(
            (name) => name.length > length && run.hasMatch(name[length]),
          )) {
        common = common.substring(0, cut.start);
      }
    }
    common = common.replaceFirst(_trailingSeparators, '');
    if (common.isNotEmpty) {
      return common;
    }
  }

  final folders = files
      .map((file) => file.path)
      .map((path) => path == null ? null : p.basename(p.dirname(path)))
      .toSet();
  final folder = folders.length == 1 ? folders.single : null;
  return folder == null || folder == '.' || folder == p.separator ? '' : folder;
}

final _trailingLetters = RegExp(r'\p{L}+$', unicode: true);
final _trailingDigits = RegExp(r'\p{N}+$', unicode: true);
final _trailingSeparators = RegExp(r'[\s\p{P}\p{S}]+$', unicode: true);
