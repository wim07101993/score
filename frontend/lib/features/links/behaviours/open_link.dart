import 'package:behaviour/behaviour.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/features/scores/behaviours/get_score_with_musicxml.dart';
import 'package:score/storage/server_unreachable_exception.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';

/// Opens a link: fetches the score it opens, and the document to draw it from.
/// It answers nothing for a link that opens nothing.
///
/// Whoever opens a link is not asked who they are, and nothing of the score is
/// kept on this device, unlike every score of the library: it is read for as
/// long as the link works, and a copy kept here would go on being read after.
/// So a link is opened with a network, every time.
class OpenLink({
  super.monitor,
  required final LinksApi api,
}) extends Behaviour<String, OpenedLink?> {
  @override
  String get description => 'open link';

  @override
  Future<OpenedLink?> action(String linkId, BehaviourTrack? track) async {
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }

    final linked = await api.getLink(linkId);
    if (linked == null) {
      return null;
    }
    // Run out, or its score deleted, in the moment between the two.
    final musicxml = await api.getLinkMusicXml(linkId);
    if (musicxml == null) {
      return null;
    }

    return OpenedLink(
      link: linked.link,
      score: ScoreWithMusicxml(
        metadata: linked.score,
        musicxml: musicxml,
        score: const MusicXmlReader().read(musicxml),
      ),
    );
  }
}
