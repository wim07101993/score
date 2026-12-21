import 'package:material_ui/material_ui.dart';
import 'package:score/features/links/models.dart';

/// The line above a score that is read through a link, saying that it is, and
/// until when: whoever reads it was handed the score for now, and should not
/// find that out by the link no longer working the night before the gig.
class const LinkNotice({
  super.key,
  required final Link link,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final expiresAt = link.expiresAt.toLocal();
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 8,
          children: [
            Icon(Icons.link, size: 18, color: theme.colorScheme.outline),
            Expanded(
              child: Text(
                'You are reading this score through a link. It works until '
                '${localizations.formatFullDate(expiresAt)} at '
                '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(expiresAt))}.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
