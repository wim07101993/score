import 'package:material_ui/material_ui.dart';

/// Narrows a list to the favourites of whoever is signed in, next to the field
/// it is searched with.
class const OnlyFavouritesButton({
  super.key,
  required final ValueNotifier<bool> onlyFavourites,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: onlyFavourites,
      builder: (context, isOn, _) => IconButton.outlined(
        tooltip: isOn ? 'Show everything' : 'Show only your favourites',
        isSelected: isOn,
        icon: const Icon(Icons.star_border),
        selectedIcon: const Icon(Icons.star),
        onPressed: () => onlyFavourites.value = !isOn,
      ),
    );
  }
}
