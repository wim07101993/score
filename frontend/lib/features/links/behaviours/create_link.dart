import 'package:behaviour/behaviour.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/storage/server_unreachable_exception.dart';

class const CreateLinkParams({
  required final String scoreId,
  required final LinkLifetime lifetime,
});

/// Makes a link to a score, for handing it to somebody who is not a viewer.
///
/// It takes the server, and nothing of it is kept on this device: the server
/// is what names a link and what opens it, so one made up here would open
/// nothing. Without a network it fails there and then.
class CreateLink({
  super.monitor,
  required final LinksApi api,
}) extends Behaviour<CreateLinkParams, Link> {
  @override
  String get description => 'create link';

  @override
  Future<Link> action(CreateLinkParams input, BehaviourTrack? track) async {
    track?.addAttribute('score', input.scoreId);
    if (!await api.canBeReached()) {
      throw const ServerUnreachableException();
    }
    return await api.createLink(input.scoreId, days: input.lifetime.days);
  }
}
