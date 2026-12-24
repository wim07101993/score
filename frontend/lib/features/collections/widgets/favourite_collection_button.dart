import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/behaviours/save_collection_favourite.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/widgets/error_snack_bar.dart';

class const FavouriteCollectionButton({
  super.key,
  required final Collection collection,
}) extends StatelessWidget {
  Future<void> _onPressed(BuildContext context) async {
    final saved = await GetIt.I<SaveCollectionFavourite>()(
      SaveCollectionFavouriteParams(
        collectionId: collection.id,
        isFavourite: !collection.isFavourite,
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
      tooltip: collection.isFavourite
          ? 'Remove from your favourites'
          : 'Add to your favourites',
      isSelected: collection.isFavourite,
      icon: const Icon(Icons.star_border),
      selectedIcon: const Icon(Icons.star),
      onPressed: () => _onPressed(context),
    );
  }
}
