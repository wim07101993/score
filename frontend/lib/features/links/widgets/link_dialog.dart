import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/links/models.dart';

/// A link that was just made, to be passed on: its address, until when it
/// works, and a button that copies it.
///
/// The address is shown as well as copied. Copying is only allowed in answer
/// to a press, and the press that made the link was answered by the server a
/// moment ago, which is too late for some browsers; and an address somebody
/// can see is one they can also select, or read out.
class const LinkDialog({
  super.key,
  required final Link link,
  required final Uri address,
}) extends StatefulWidget {
  @override
  State<LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState() extends State<LinkDialog> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: '${widget.address}'));
    if (mounted) {
      setState(() => _copied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final expiresAt = widget.link.expiresAt.toLocal();
    return AlertDialog(
      title: const Text('A link to this score'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Anyone who has this link can read this score, without an '
              'account, until ${localizations.formatFullDate(expiresAt)} at '
              '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(expiresAt))}. '
              'After that it stops working by itself.',
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  '${widget.address}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: 'RobotoMono',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
        FilledButton.icon(
          onPressed: _copy,
          icon: Icon(_copied ? Icons.check : Icons.copy),
          label: Text(_copied ? 'Copied' : 'Copy link'),
        ),
      ],
    );
  }
}
