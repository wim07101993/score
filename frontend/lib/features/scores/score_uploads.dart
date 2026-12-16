import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:uuid/uuid.dart';

/// Files on their way to becoming scores, each with how far it got.
///
/// Uploading a book is uploading a couple of hundred files, and the one thing
/// that must not happen is the book stopping at the first file the server did
/// not like. So every file is a thing of its own: it is read, sent and either
/// uploaded or failed with the reason, whatever the files around it did, and a
/// failed one can be sent again on its own without the others being sent twice.
///
/// Only [concurrency] are on their way at once. All of them at the same time is
/// a couple of hundred requests at a server that is one small machine, from a
/// browser that would queue most of them anyway, with every one of those
/// documents read into memory while it waits. One at a time leaves the line
/// idle while the server stores each; a handful keeps it busy without either
/// end noticing.
///
/// What uploading one file *is* is [upload], given the id the score is to
/// have and the MusicXML read from the file, and throwing when it did not
/// work: putting the score on the server, and for a book, putting it in the
/// collection as well.
///
/// This is what a page of uploads is drawn from, and lives as long as that
/// page. A file that is on its way when the page goes away still lands; one
/// that is still waiting is not sent.
class ScoreUploads({
  required final Future<void> Function(String scoreId, String musicXml) upload,
}) extends ChangeNotifier {
  static const concurrency = 3;

  final List<ScoreUpload> _uploads = [];
  int _sending = 0;
  Completer<void>? _settled;
  bool _disposed = false;

  List<ScoreUpload> get uploads => List.unmodifiable(_uploads);

  bool get isBusy => _uploads.any(
    (upload) =>
        upload.state == ScoreUploadState.waiting ||
        upload.state == ScoreUploadState.uploading,
  );

  Iterable<ScoreUpload> get uploaded =>
      _uploads.where((upload) => upload.state == ScoreUploadState.uploaded);

  Iterable<ScoreUpload> get failed =>
      _uploads.where((upload) => upload.state == ScoreUploadState.failed);

  /// Sends [files], after whatever is already on its way, and completes once
  /// nothing is waiting or being sent any more, these or any others.
  Future<void> add(Iterable<PickedMusicXmlFile> files) {
    _uploads.addAll(files.map(ScoreUpload._));
    return _sendWhatIsWaiting();
  }

  /// Sends a file that failed again, as the score it was going to be: a first
  /// try whose answer never arrived may well have reached the server, and
  /// sending it under a new id would make it two scores.
  Future<void> retry(ScoreUpload upload) {
    if (upload.state == ScoreUploadState.failed) {
      upload._wait();
    }
    return _sendWhatIsWaiting();
  }

  Future<void> retryFailed() {
    for (final upload in failed) {
      upload._wait();
    }
    return _sendWhatIsWaiting();
  }

  Future<void> _sendWhatIsWaiting() {
    final settled = _settled ??= Completer<void>();
    _sendNext();
    return settled.future;
  }

  void _sendNext() {
    while (!_disposed && _sending < concurrency) {
      final next = _uploads
          .where((upload) => upload.state == ScoreUploadState.waiting)
          .firstOrNull;
      if (next == null) {
        break;
      }
      _sending++;
      next._state = ScoreUploadState.uploading;
      unawaited(_send(next));
    }
    if (_sending == 0) {
      _settled?.complete();
      _settled = null;
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> _send(ScoreUpload upload) async {
    try {
      await this.upload(upload.scoreId, await upload.file.read());
      upload
        .._state = ScoreUploadState.uploaded
        .._failure = null;
    } catch (error) {
      upload
        .._state = ScoreUploadState.failed
        .._failure = error;
    } finally {
      _sending--;
      _sendNext();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum ScoreUploadState() {
  waiting,
  uploading,
  uploaded,
  failed,
}

/// One file of [ScoreUploads].
class ScoreUpload._(final PickedMusicXmlFile file) {
  /// Chosen once, when the file is picked, so that sending it again is
  /// writing the same score again rather than a second one.
  final String scoreId = const Uuid().v4();

  ScoreUploadState _state = ScoreUploadState.waiting;
  ScoreUploadState get state => _state;

  Object? _failure;

  /// Why the file did not upload, when it did not.
  Object? get failure => _failure;

  void _wait() => _state = ScoreUploadState.waiting;
}
