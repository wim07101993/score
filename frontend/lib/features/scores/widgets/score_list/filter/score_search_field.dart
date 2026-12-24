import 'package:material_ui/material_ui.dart';

class const ScoreSearchField({
  super.key,
  required final TextEditingController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        hintText: 'title, creator, genre or tag',
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
