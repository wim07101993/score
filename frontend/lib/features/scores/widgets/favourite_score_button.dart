import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/scores/behaviours/save_score_favourite.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/widgets/error_snack_bar.dart';

class const FavouriteScoreButton({
  super.key,
  required final Score score,
}) extends StatelessWidget {
  Future<void> _onPressed(BuildContext context) async {
    final saved = await GetIt.I<SaveScoreFavourite>()(
      SaveScoreFavouriteParams(
        scoreId: score.id,
        isFavourite: !score.isFavourite,
      ),
    );
    if (saved case Failed(:final reason) when context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        errorSnackBar('Your favourites could not be changed: $reason'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: score.isFavourite
          ? 'Remove from your favourites'
          : 'Add to your favourites',
      isSelected: score.isFavourite,
      icon: const Icon(Icons.star_border),
      selectedIcon: const Icon(Icons.star),
      onPressed: () => _onPressed(context),
    );
  }
}
