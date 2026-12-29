import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/notifiers/set_notifier.dart';

class ScoreFilter() extends ChangeNotifier {
  this
    : query = TextEditingController(),
      composers = SetNotifier({}),
      lyricists = SetNotifier({}),
      instruments = SetNotifier({}),
      languages = SetNotifier({}),
      genres = SetNotifier({}),
      tags = SetNotifier({}),
      onlyFavourites = ValueNotifier(false) {
    _subscribeToAll();
  }

  final TextEditingController query;
  final SetNotifier<String> composers;
  final SetNotifier<String> lyricists;
  final SetNotifier<String> instruments;
  final SetNotifier<String> languages;
  final SetNotifier<String> genres;
  final SetNotifier<String> tags;
  final ValueNotifier<bool> onlyFavourites;

  int get count =>
      composers.length +
      lyricists.length +
      instruments.length +
      languages.length +
      genres.length +
      tags.length +
      (onlyFavourites.value ? 1 : 0);

  bool call(Score score, {String? otherTitle}) {
    return (!onlyFavourites.value || score.isFavourite) &&
        _fieldContainsAny(score.creators.composers, composers) &&
        _fieldContainsAny(score.creators.lyricists, lyricists) &&
        _fieldContainsAny(
          score.instruments.map(instrumentName).toList(growable: false),
          instruments,
        ) &&
        _fieldContainsAny(score.languages, languages) &&
        _fieldContainsAny(score.genres, genres) &&
        _fieldContainsAny(score.tags, tags) &&
        score.matches(query.text, otherTitle: otherTitle);
  }

  bool _fieldContainsAny(
    List<String> field,
    Set<String> possibilities,
  ) {
    if (possibilities.isEmpty) {
      return true;
    }
    return field.any(possibilities.contains);
  }

  void clear() {
    holdChangesWhile(() {
      composers.clear();
      lyricists.clear();
      instruments.clear();
      languages.clear();
      genres.clear();
      tags.clear();
      onlyFavourites.value = false;
    });
  }

  void _subscribeToAll() {
    query.addListener(notifyListeners);
    composers.addListener(notifyListeners);
    lyricists.addListener(notifyListeners);
    instruments.addListener(notifyListeners);
    languages.addListener(notifyListeners);
    genres.addListener(notifyListeners);
    tags.addListener(notifyListeners);
    onlyFavourites.addListener(notifyListeners);
  }

  void _unsubscribeToAll() {
    query.removeListener(notifyListeners);
    composers.removeListener(notifyListeners);
    lyricists.removeListener(notifyListeners);
    instruments.removeListener(notifyListeners);
    languages.removeListener(notifyListeners);
    genres.removeListener(notifyListeners);
    tags.removeListener(notifyListeners);
    onlyFavourites.removeListener(notifyListeners);
  }

  void holdChangesWhile(void Function() func) {
    _unsubscribeToAll();
    try {
      func();
    } finally {
      _subscribeToAll();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _unsubscribeToAll();
    query.dispose();
    composers.dispose();
    lyricists.dispose();
    instruments.dispose();
    languages.dispose();
    genres.dispose();
    tags.dispose();
    onlyFavourites.dispose();
    super.dispose();
  }
}
