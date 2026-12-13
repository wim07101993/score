import 'package:material_ui/material_ui.dart';

class const OfflineNotice({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'The server cannot be reached. What is here is what this device'
          ' knows; changes can be made again once it can be reached.',
        ),
      ),
    );
  }
}
