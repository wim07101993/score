import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/widgets/score_detail/upload_score_button.dart';

class const NewScoreBody({
  super.key,
  required final void Function(String scoreId) onUploaded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Choose a MusicXML file to upload.'),
          const SizedBox(height: 16),
          UploadScoreButton(scoreId: null, onUploaded: onUploaded),
        ],
      ),
    );
  }
}
