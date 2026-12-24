import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/behaviours/save_score_metadata.dart';
import 'package:score/features/scores/debouncer.dart';
import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/widgets/score_detail/name_list_field.dart';
import 'package:score/widgets/unsaved_changes_guard.dart';

/// What a score says about itself, as an editor changes it.
///
/// It is written as it is changed, the way everything else in the app is, and
/// there is nothing to press. What counts as a change is a field that is left
/// or submitted, and a name that is added or taken out — not a keystroke. Every
/// write rewrites the score's document on the server and has every device that
/// holds it fetch it again, so a title is written once it has been typed
/// rather than once for every letter of it. The writes are also held back a
/// moment, so that taking three tags out is one write, and whatever is still
/// waiting goes out when the editor is closed, the page is left or the app is
/// put away.
///
/// A write needs the server, like an upload does. One that cannot reach it says
/// so, keeps what was typed on screen, and is tried again with the next change
/// or with Try again; leaving the page then asks first.
///
/// What the score is played on is shown and not changed. It is read out of the
/// parts, and is changed by replacing the score.
class const ScoreMetadataEditor({
  super.key,
  required final Score score,
  required final VoidCallback onDone,
}) extends StatefulWidget {
  @override
  State<ScoreMetadataEditor> createState() => _ScoreMetadataEditorState();
}

class _ScoreMetadataEditorState() extends State<ScoreMetadataEditor> {
  static const writeDelay = Duration(milliseconds: 600);

  /// What the server has, as far as this editor knows: what the score said
  /// when it was opened or last came back from the store, or what was last
  /// written. A change is only sent when what is on screen differs from it.
  late ScoreMetadata _stored = ScoreMetadata.ofScore(widget.score);

  late final _workTitle = TextEditingController(text: _stored.workTitle);
  late final _workNumber = TextEditingController(text: _stored.workNumber);
  late final _movementTitle = TextEditingController(
    text: _stored.movementTitle,
  );
  late final _movementNumber = TextEditingController(
    text: _stored.movementNumber,
  );
  late final _copyright = TextEditingController(text: _stored.copyright);
  late final List<FocusNode> _fieldFocus = List.generate(5, (_) => FocusNode());
  late List<String> _composers = _stored.composers;
  late List<String> _lyricists = _stored.lyricists;
  late List<String> _languages = _stored.languages;
  late List<String> _genres = _stored.genres;
  late List<String> _tags = _stored.tags;

  Object? _failure;

  /// Whether something was handed on to be written and has not been answered
  /// yet. The debouncer knows too, but only says so once it has tidied up
  /// after a write, which is after the page was told the write is done.
  bool _saving = false;
  bool _hasWritten = false;
  bool _doneOnceWritten = false;

  late final _writes = Debouncer<ScoreMetadata>(
    delay: writeDelay,
    func: _write,
  );
  late final AppLifecycleListener _lifecycle;

  ScoreMetadata get _onScreen => ScoreMetadata(
    workTitle: _workTitle.text.trim(),
    workNumber: _workNumber.text.trim(),
    movementTitle: _movementTitle.text.trim(),
    movementNumber: _movementNumber.text.trim(),
    composers: _composers,
    lyricists: _lyricists,
    languages: _languages,
    tags: _tags,
    copyright: copyrightLines(_copyright.text).join('\n'),
    genres: _genres,
  );

  bool get _isUnsent => _failure != null && _onScreen != _stored;

  @override
  void initState() {
    super.initState();
    for (final focus in _fieldFocus) {
      focus.addListener(() {
        if (!focus.hasFocus) {
          _commit();
        }
      });
    }
    _lifecycle = AppLifecycleListener(onHide: _flush, onPause: _flush);
  }

  @override
  void didUpdateWidget(ScoreMetadataEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = ScoreMetadata.ofScore(widget.score);
    if (incoming == _stored) {
      return;
    }
    // What the store says now — the server's answer to a write, or a sync
    // bringing in what was corrected elsewhere — is shown in every field that
    // still shows what was stored before. A field that was changed here and
    // not written yet is the editor's, and is not typed over; nor is it sent
    // back over what came in for the fields next to it.
    final before = _stored;
    final onScreen = _onScreen;
    _stored = incoming;
    void takeIfUntouched(
      TextEditingController field,
      String shown,
      String was,
      String now,
    ) {
      if (shown == was && shown != now) field.text = now;
    }

    takeIfUntouched(
      _workTitle,
      onScreen.workTitle,
      before.workTitle,
      incoming.workTitle,
    );
    takeIfUntouched(
      _workNumber,
      onScreen.workNumber,
      before.workNumber,
      incoming.workNumber,
    );
    takeIfUntouched(
      _movementTitle,
      onScreen.movementTitle,
      before.movementTitle,
      incoming.movementTitle,
    );
    takeIfUntouched(
      _movementNumber,
      onScreen.movementNumber,
      before.movementNumber,
      incoming.movementNumber,
    );
    takeIfUntouched(
      _copyright,
      onScreen.copyright,
      before.copyright,
      incoming.copyright,
    );
    if (listEquals(onScreen.composers, before.composers)) {
      _composers = incoming.composers;
    }
    if (listEquals(onScreen.lyricists, before.lyricists)) {
      _lyricists = incoming.lyricists;
    }
    if (listEquals(onScreen.languages, before.languages)) {
      _languages = incoming.languages;
    }
    if (listEquals(onScreen.genres, before.genres)) {
      _genres = incoming.genres;
    }
    if (listEquals(onScreen.tags, before.tags)) {
      _tags = incoming.tags;
    }
    // A write still waiting holds what was on screen when it was queued, and
    // goes out from what is stored now. Left as it was, everything that just
    // came in would look taken out by the editor, and be taken out of the
    // document. It is brought up to date; when it goes out stays the same.
    if (_writes.waiting != null) {
      _writes.waiting = (_onScreen,);
    }
  }

  @override
  void dispose() {
    _flush();
    _lifecycle.dispose();
    for (final focus in _fieldFocus) {
      focus.dispose();
    }
    _workTitle.dispose();
    _workNumber.dispose();
    _movementTitle.dispose();
    _movementNumber.dispose();
    _copyright.dispose();
    super.dispose();
  }

  /// Sends what is on screen, if it says something the server does not have
  /// or something is already on its way that it should overtake.
  void _commit() {
    final onScreen = _onScreen;
    if (onScreen == _stored && !_writes.isPending) {
      return;
    }
    _writes.invoke(onScreen);
    if (mounted) setState(() => _saving = true);
  }

  /// Sends what is on screen and whatever is waiting right away, rather than
  /// once the moment is up.
  void _flush() {
    if (_onScreen != _stored) {
      _writes.invoke(_onScreen);
      _saving = true;
    }
    _writes.flush();
  }

  Future<void> _write(ScoreMetadata metadata) async {
    final result = await GetIt.I<SaveScoreMetadata>()(
      // What the server had as far as this editor knows, read when the write
      // goes out rather than when it was queued: writes go one at a time, so
      // a write queued behind another starts from what that one wrote.
      SaveScoreMetadataParams(
        scoreId: widget.score.id,
        metadata: metadata,
        before: _stored,
      ),
    );
    switch (result) {
      case Success():
        _stored = metadata;
        _failure = null;
        _hasWritten = true;
      case Failed(:final reason):
        _failure = reason;
    }
    _saving = _writes.waiting != null;
    if (!mounted) {
      return;
    }
    setState(() {});
    if (_doneOnceWritten &&
        _failure == null &&
        _writes.waiting == null &&
        _onScreen == _stored) {
      widget.onDone();
    }
  }

  Future<void> _done() async {
    // Leaving a field is what writes it, and a name still being typed is
    // added when its field is left; both land once the focus has moved.
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.delayed(Duration.zero);
    if (!mounted) {
      return;
    }
    if (_onScreen == _stored && !_writes.isPending) {
      widget.onDone();
      return;
    }
    setState(() => _doneOnceWritten = true);
    _flush();
  }

  void _tryAgain() {
    setState(() => _failure = null);
    _flush();
  }

  void _changeNames(void Function() change) {
    setState(change);
    _commit();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = widget.score;
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.outline,
    );
    final instruments = score.instruments.map(instrumentName).join(', ');

    return UnsavedChangesGuard(
      unsaved: _isUnsent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: _field(_workTitle, _fieldFocus[0], 'Work title'),
              ),
              Expanded(
                flex: 2,
                child: _field(_workNumber, _fieldFocus[1], 'Work number'),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: _field(_movementTitle, _fieldFocus[2], 'Movement title'),
              ),
              Expanded(
                flex: 2,
                child: _field(
                  _movementNumber,
                  _fieldFocus[3],
                  'Movement number',
                ),
              ),
            ],
          ),
          NameListField(
            label: 'Composed by',
            hintText: 'Add a composer',
            names: _composers,
            onChanged: (names) => _changeNames(() => _composers = names),
          ),
          NameListField(
            label: 'Lyrics by',
            hintText: 'Add a lyricist',
            names: _lyricists,
            onChanged: (names) => _changeNames(() => _lyricists = names),
          ),
          NameListField(
            label: 'Lyrics in',
            hintText: 'Add a language code, such as nl',
            names: _languages,
            validator: (language) => isLanguageCode(language ?? '')
                ? null
                : 'Use the code of the language, such as nl or pt-BR.',
            onChanged: (languages) =>
                _changeNames(() => _languages = languages),
          ),
          TextField(
            controller: _copyright,
            focusNode: _fieldFocus[4],
            keyboardType: TextInputType.multiline,
            minLines: 1,
            maxLines: null,
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Copyright',
              helperText: 'A line for each rights statement.',
            ),
          ),
          NameListField(
            label: 'Genres',
            hintText: 'Add a genre',
            names: _genres,
            onChanged: (genres) => _changeNames(() => _genres = genres),
          ),
          NameListField(
            label: 'Tags',
            hintText: 'Add a tag',
            names: _tags,
            onChanged: (names) => _changeNames(() => _tags = names),
          ),
          if (score.instruments.isNotEmpty)
            Text(
              'Written for $instruments. This is read from the music itself; '
              'replace the score to change it.',
              style: quiet,
            ),
          Row(
            children: [
              Expanded(child: _status(quiet)),
              if (_failure != null)
                TextButton(
                  onPressed: _tryAgain,
                  child: const Text('Try again'),
                ),
              FilledButton.tonalIcon(
                onPressed: _done,
                icon: const Icon(Icons.check),
                label: const Text('Done'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    FocusNode focus,
    String label,
  ) {
    return TextField(
      controller: controller,
      focusNode: focus,
      decoration: InputDecoration(isDense: true, labelText: label),
      onSubmitted: (_) => _commit(),
    );
  }

  Widget _status(TextStyle? style) {
    final failure = _failure;
    final text = switch ((_saving, failure, _hasWritten)) {
      (true, _, _) => 'Saving…',
      (false, final failure?, _) => 'Not saved: $failure',
      (false, null, true) => 'Saved, in the score file too.',
      (false, null, false) => 'Saved as you change it, in the score file too.',
    };
    return Text(text, style: style);
  }
}
