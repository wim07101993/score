import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/scores/instruments.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';

/// A file as it will be once it is uploaded: what the library will list it as,
/// over the score itself, drawn the way it will be drawn when it is opened.
///
/// The listing is [listing], read out of the file the way the server reads it,
/// so that what the player checks here is what they will look the score up by
/// afterwards — an exporter that wrote the arranger as the composer, or no
/// title at all, is found out now. Replacing a score shows what it is listed
/// as [before] next to every line that changes: uploading a file again reads
/// all of it out of the new file, and a title that was corrected in the app is
/// undone by a file that still has the old one.
///
/// [drawing] is the score drawn, owned by whoever read the file; `null` when it
/// could not be drawn, which [cannotBeDrawn] then says why. [action] is what
/// can be done with the file, beside its title, where it costs the score no
/// room.
class const ScorePreview({
  super.key,
  required final Score listing,
  required final String? fileName,
  required final SheetController? drawing,
  final Object? cannotBeDrawn,
  final Score? before,
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drawing = this.drawing;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A long list of instruments does not get to push the score off a
          // phone: the score is what is being reviewed.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.4),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: _Listing(
                listing: listing,
                before: before,
                fileName: fileName,
                action: action,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: drawing != null
                ? ValueListenableBuilder(
                    valueListenable: GetIt.I<SettingsNotifier>(),
                    builder: (context, settings, _) => ScoreSheet(
                      controller: drawing,
                      layout: settings.sheetLayout,
                    ),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        [
                          _cannotBeDrawnHere,
                          if (cannotBeDrawn != null) '$cannotBeDrawn',
                        ].join('\n\n'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

const _cannotBeDrawnHere =
    'This score cannot be drawn here, so it cannot be read in the app once it '
    'is uploaded.';

class const _Listing({
  required final Score listing,
  required final Score? before,
  required final String? fileName,
  required final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final before = this.before;
    final faint = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.outline,
    );

    String names(List<String> names) => names.join(', ');
    String instruments(Score score) =>
        score.instruments.map(instrumentName).join(', ');

    // Label, what it will say, and what it says now. The same lines as the
    // score's own page lists, in the same order, so that what is checked here
    // is recognisable there.
    final lines = [
      (
        'Composed by',
        names(listing.creators.composers),
        before == null ? null : names(before.creators.composers),
      ),
      (
        'Lyrics by',
        names(listing.creators.lyricists),
        before == null ? null : names(before.creators.lyricists),
      ),
      (
        'Work Number',
        listing.work?.number ?? '',
        before == null ? null : before.work?.number ?? '',
      ),
      (
        'Work Title',
        listing.work?.title ?? '',
        before == null ? null : before.work?.title ?? '',
      ),
      (
        'Movement Number',
        listing.movement?.number ?? '',
        before == null ? null : before.movement?.number ?? '',
      ),
      (
        'Movement Title',
        listing.movement?.title ?? '',
        before == null ? null : before.movement?.title ?? '',
      ),
      (
        'Instruments',
        instruments(listing),
        before == null ? null : instruments(before),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(listing.title, style: theme.textTheme.titleLarge),
            ),
            ?action,
          ],
        ),
        if (before != null && before.title != listing.title)
          Text('Listed as “${before.title}” until now', style: faint),
        if (fileName != null) Text(fileName!, style: faint),
        for (final (label, value, was) in lines)
          if (value.trim().isNotEmpty || (was ?? '').trim().isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 130, child: Text(label, style: faint)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value.trim().isEmpty ? '—' : value),
                      if (was != null && was != value)
                        Text(
                          was.trim().isEmpty ? 'Empty until now' : 'Was $was',
                          style: faint,
                        ),
                    ],
                  ),
                ),
              ],
            ),
      ],
    );
  }
}
