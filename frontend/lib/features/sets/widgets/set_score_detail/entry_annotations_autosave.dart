import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:score/features/notation/annotations/annotations_controller.dart';
import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/scores/debouncer.dart';
import 'package:score/features/sets/behaviours/save_set_entry_annotations.dart';
import 'package:score/features/sets/behaviours/send_unsent_annotations.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/unsent_annotations.dart';

/// Keeps what is drawn on one entry of a set as it is drawn: on the device, and
/// from there on the server.
class EntryAnnotationsAutosave({
  required final String setId,
  required SetEntry entry,
  required final void Function(Exception reason) onFailed,
}) {
  this {
    annotations.addListener(_onAnnotationsChanged);
  }

  static const delay = Duration(seconds: 1);

  final String entryId = entry.id;
  final String? scoreId = entry.scoreId;
  final AnnotationsController annotations = AnnotationsController(
    strokes: entry.strokes,
  );

  /// What the store is known to have.
  List<Stroke> _saved = entry.strokes;

  /// What was on the score when it was last looked at: the controller also says
  /// so when only the pencil was picked up.
  List<Stroke> _seen = entry.strokes;

  late final _debouncer = Debouncer<List<Stroke>>(delay: delay, func: _save);

  bool get _hasUnsaved => !identical(_seen, _saved);

  /// Shows what the store has for the entry now, such as what was drawn on
  /// another device. Not over strokes that are still to be written.
  void takeStored(List<Stroke> stored) {
    // In another order it is still the same drawing, and not worth forgetting
    // what can be undone for.
    if (_hasUnsaved || setEquals(stored.toSet(), _saved.toSet())) {
      return;
    }
    _saved = _seen = stored;
    annotations.replaceStrokes(stored);
  }

  /// Writes what is not written yet without waiting any longer.
  void flush() {
    if (_hasUnsaved && !_debouncer.isPending) {
      _debouncer.invoke(_seen);
    }
    _debouncer.flush();
  }

  void dispose() {
    flush();
    annotations.dispose();
  }

  void _onAnnotationsChanged() {
    final strokes = annotations.strokes;
    if (identical(strokes, _seen)) {
      return;
    }
    _seen = strokes;
    _debouncer.invoke(strokes);
  }

  Future<void> _save(List<Stroke> strokes) async {
    final before = _saved.toSet();
    final after = strokes.toSet();
    final result = await GetIt.I<SaveSetEntryAnnotations>()(
      UnsentAnnotations(
        setId: setId,
        entryId: entryId,
        scoreId: scoreId,
        added: after.difference(before).toList(growable: false),
        erased: before.difference(after).toList(growable: false),
      ),
    );
    switch (result) {
      case Success():
        _saved = strokes;
        // Not waited for: without a network that can take a minute, and what
        // is drawn next should be kept before that.
        unawaited(_send());
      case Failed(:final reason):
        onFailed(reason);
    }
  }

  Future<void> _send() async {
    if (await GetIt.I<SendUnsentAnnotations>()() case Failed(:final reason)) {
      onFailed(reason);
    }
  }
}
