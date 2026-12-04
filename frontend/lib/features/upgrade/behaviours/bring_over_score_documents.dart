import 'package:behaviour/behaviour.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';

class BringOverScoreDocuments({
  super.monitor,
  required final PreviousVersionStore previous,
  required final ScoreDocuments documents,
}) extends BehaviourWithoutInput<void> {
  static const _doneKey = 'score_documents_brought_over';

  @override
  String get description =>
      'bringing over the scores the previous version kept on this device';

  @override
  Future<void> action(BehaviourTrack? track) async {
    if (await previous.setting(_doneKey) != null) {
      return;
    }
    for (final MapEntry(key: scoreId, value: musicXml)
        in (await previous.documents()).entries) {
      if (musicXml.isEmpty || await documents.read(scoreId) != null) {
        continue;
      }
      await documents.write(scoreId, musicXml);
    }
    await previous.keepSetting(_doneKey, 'true');
  }
}
