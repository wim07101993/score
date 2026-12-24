import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/behaviours/save_set_favourite.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/widgets/error_snack_bar.dart';

class const FavouriteSetButton({
  super.key,
  required final ScoreSet set,
}) extends StatelessWidget {
  Future<void> _onPressed(BuildContext context) async {
    final saved = await GetIt.I<SaveSetFavourite>()(
      SaveSetFavouriteParams(
        setId: set.id,
        isFavourite: !set.isFavourite,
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
      tooltip: set.isFavourite
          ? 'Remove from your favourites'
          : 'Add to your favourites',
      isSelected: set.isFavourite,
      icon: const Icon(Icons.star_border),
      selectedIcon: const Icon(Icons.star),
      onPressed: () => _onPressed(context),
    );
  }
}
