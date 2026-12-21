import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';

/// A link to one score: a way of reading it that asks for no account and no
/// role, and that stops working by itself. It is how a score is handed to
/// somebody who is not a viewer.
class const Link({
  required final String id,
  required final DateTime expiresAt,
}) {
  /// Where the link is opened: a page of the web app, whichever platform made
  /// it, since whoever is handed one has a browser and may have nothing else.
  Uri addressIn(Uri webApp) => webApp.resolve('links/$id');
}

/// How long a link can be made to work for. The server takes any number of
/// days up to a month; these are the three worth choosing between.
enum LinkLifetime({
  required final int days,
  required final String label,
}) {
  day(days: 1, label: 'a day'),
  week(days: 7, label: 'a week'),
  month(days: 30, label: '30 days'),
}

/// What a link opens: the score, and the link it was opened through, which
/// says until when.
class const OpenedLink({
  required final Link link,
  required final ScoreWithMusicxml score,
});
