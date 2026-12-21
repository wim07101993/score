import 'package:material_ui/material_ui.dart';

/// A link that could not be opened, which is not a link that opens nothing:
/// the server could not be asked, or did not answer what was asked. Why is
/// said, and it can be tried again, since a link is only ever opened with a
/// network and the next try may have one.
class const LinkNotOpened({
  super.key,
  required final Exception failure,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              'This link could not be opened.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            Text('$failure', textAlign: TextAlign.center),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
