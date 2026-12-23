import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/score_details.dart';

/// Files the player picked to upload, looked at before any of them is sent.
///
/// Picking a file used to be sending it, and the first chance to see what a
/// file held was the score it had already become. Some files are not what the
/// player took them for — the part instead of the score, last year's version,
/// a cover page exported as MusicXML — and a book is a couple of hundred files,
/// so here they are kept back until the player says to send them ([submit]),
/// and dropped ([drop]) or added to ([add]) until then.
///
/// **What each file will be listed as is read from every file, one at a time.**
/// The title, the composers, whether it is a score at all: that is what the
/// player scans a list of two hundred files for, and a file that is not a score
/// is better found out here, with a reason, than as a failed upload later. It
/// is read the way the server reads it ([readScoreDetails], the same code
/// [UploadScore] checks a file with before sending it), and only what it says
/// is kept: the document is let go of as soon as the few lines that list it
/// are read out of it. One file at a time, so that a book is never two hundred
/// documents in memory at once, and so that the page stays responsive while it
/// is going on.
///
/// **Drawing a file is not done here.** Laying a score out is the expensive
/// part, and only the file the player is looking at needs it: the page asks
/// for that file's document ([read]) when it shows it and lets go of it when
/// it shows another, so however many files are picked, one of them is drawn.
///
/// The documents are read again when they are sent, rather than kept from here:
/// [ScoreUploads] reads each one as its turn comes, which is what keeps a book
/// from being held in memory for as long as the slowest upload takes.
class UploadReview() extends ChangeNotifier {
  final List<FileUnderReview> _files = [];
  final Map<FileUnderReview, Future<String?>> _reading = {};
  bool _checking = false;
  bool _disposed = false;

  List<FileUnderReview> get files => List.unmodifiable(_files);

  bool get isEmpty => _files.isEmpty;

  /// The files [submit] would send: every one but those known not to be a
  /// score. Those the server would refuse anyway, so sending them is a failure
  /// to wait for and nothing else; they stay on the list, saying why, until
  /// the player drops them.
  List<FileUnderReview> get toUpload =>
      _files.where((file) => file.unreadable == null).toList(growable: false);

  Iterable<FileUnderReview> get unreadable =>
      _files.where((file) => file.unreadable != null);

  /// Adds [picked] after the files already here, and starts reading what each
  /// will be listed as.
  ///
  /// A file that is already here is not added twice, where the platform says
  /// where a file is: picking the same folder twice on a desktop would
  /// otherwise be every score of it uploaded twice. A browser and a phone do
  /// not say, and two files of the same name may well be two different files.
  void add(Iterable<PickedMusicXmlFile> picked) {
    final here = {
      for (final file in _files)
        if (file.file.path != null) file.file.path,
    };
    for (final file in picked) {
      if (file.path != null && !here.add(file.path)) {
        continue;
      }
      _files.add(FileUnderReview._(file));
    }
    _notify();
    unawaited(_readWhatIsNotRead());
  }

  void drop(FileUnderReview file) {
    _files.remove(file);
    _notify();
  }

  void dropUnreadable() {
    _files.removeWhere((file) => file.unreadable != null);
    _notify();
  }

  /// The MusicXML in [file], read now, for drawing it; `null` when it is not a
  /// score, which [FileUnderReview.unreadable] then says why. What the file
  /// will be listed as is read on the way.
  ///
  /// Nothing here keeps the document: whoever asked for it holds it for as
  /// long as they need it, and a file asked for while it is already being read
  /// is read once.
  Future<String?> read(FileUnderReview file) =>
      _reading[file] ??= _read(file).whenComplete(() {
        // Not `=> _reading.remove(file)`: that hands back the future being
        // completed, which whenComplete would then wait for, forever.
        _reading.remove(file);
      });

  Future<String?> _read(FileUnderReview file) async {
    try {
      final musicXml = await file.file.read();
      final listing = readScoreDetails(
        scoreId: '',
        musicXml: musicXml,
        lastChangedAt: DateTime.now().toUtc(),
      );
      if (listing == null) {
        // In the words UploadScore refuses it with, which is what the player
        // would have read had it been sent.
        throw const FormatException('This file is not a MusicXML score.');
      }
      file
        .._listing = listing
        .._unreadable = null;
      return musicXml;
    } catch (error) {
      file._unreadable = error;
      return null;
    } finally {
      _notify();
    }
  }

  /// Says that [file] could not be drawn, which the player is shown: a score
  /// the app cannot draw is one nobody can read in it. It is still sent if the
  /// player keeps it, since the server takes it and the file may be read
  /// elsewhere; that is theirs to decide, with the reason in front of them.
  void cannotBeDrawn(FileUnderReview file, Object reason) {
    file._cannotBeDrawn = reason;
    _notify();
  }

  /// Hands over the files to send, and is empty afterwards: what was reviewed
  /// is from here on an upload, and a file is not read again for a review
  /// nobody is looking at any more.
  List<PickedMusicXmlFile> submit() {
    final files = toUpload.map((file) => file.file).toList(growable: false);
    _files.clear();
    _notify();
    return files;
  }

  Future<void> _readWhatIsNotRead() async {
    if (_checking) {
      return;
    }
    _checking = true;
    try {
      while (!_disposed) {
        // A file the page is reading already is skipped rather than waited
        // for: it is being read, which is all this is for.
        final next = _files
            .where((file) => !file.isRead && !_reading.containsKey(file))
            .firstOrNull;
        if (next == null) {
          break;
        }
        await read(next);
        // A frame in between: reading a big document takes long enough to
        // be noticed, and two hundred of them back to back would be a page
        // that does not answer.
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      _checking = false;
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// One file of [UploadReview], and as much as is known about it so far.
class FileUnderReview._(final PickedMusicXmlFile file) {
  Score? _listing;

  /// What the library will list the file as once it is uploaded, read out of
  /// it the way the server will; `null` until it is read, and for a file that
  /// is not a score.
  Score? get listing => _listing;

  Object? _unreadable;

  /// Why the file is not a score, when it is not one.
  Object? get unreadable => _unreadable;

  Object? _cannotBeDrawn;

  /// Why the file could not be drawn, when it was looked at and could not be.
  Object? get cannotBeDrawn => _cannotBeDrawn;

  bool get isRead => _listing != null || _unreadable != null;
}
