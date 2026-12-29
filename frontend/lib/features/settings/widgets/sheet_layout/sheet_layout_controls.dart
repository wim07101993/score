import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/settings/widgets/look_slider.dart';

class const SheetLayoutControls({
  super.key,
  required final SheetLayout layout,

  /// Called all the while a slider is dragged.
  required final ValueChanged<SheetLayout> onChanged,

  /// Called with what is to be kept.
  required final ValueChanged<SheetLayout> onCommitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final measuresPerLine = layout.measuresPerLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Room'),
        _slider(
          'Between notes',
          layout.noteSpacing,
          (share) => layout.copyWith(noteSpacing: share),
        ),
        _slider(
          'Between staves',
          layout.staffSpacing,
          (share) => layout.copyWith(staffSpacing: share),
        ),
        _slider(
          'Between lines',
          layout.lineSpacing,
          (share) => layout.copyWith(lineSpacing: share),
        ),
        const _Heading('Size'),
        _slider(
          'Lyrics',
          layout.lyricSize,
          (share) => layout.copyWith(lyricSize: share),
        ),
        _slider(
          'Chord symbols',
          layout.chordSize,
          (share) => layout.copyWith(chordSize: share),
        ),
        const _Heading('Lines'),
        ListTile(
          title: const Text('Most measures on a line'),
          trailing: DropdownButton<int?>(
            value: measuresPerLine,
            onChanged: (count) =>
                onCommitted(layout.copyWith(measuresPerLine: () => count)),
            items: [
              const DropdownMenuItem(child: Text('What fits')),
              for (
                var count = 1;
                count <= SheetLayout.mostMeasuresPerLine;
                count++
              )
                DropdownMenuItem(value: count, child: Text('$count')),
            ],
          ),
        ),
        SwitchListTile(
          title: const Text('End lines where the printed page does'),
          subtitle: Text(
            measuresPerLine == null
                ? 'On a phone lines always end where they are full.'
                : 'Not with a set number of measures on a line.',
          ),
          value: layout.followsPrintedLines && measuresPerLine == null,
          onChanged: measuresPerLine == null
              ? (follows) =>
                    onCommitted(layout.copyWith(followsPrintedLines: follows))
              : null,
        ),
        ListTile(
          title: const Text('Measure numbers'),
          trailing: DropdownButton<MeasureNumbers>(
            value: layout.measureNumbers,
            onChanged: (numbers) =>
                onCommitted(layout.copyWith(measureNumbers: numbers)),
            items: [
              for (final numbers in MeasureNumbers.values)
                DropdownMenuItem(
                  value: numbers,
                  child: Text(switch (numbers) {
                    MeasureNumbers.never => 'None',
                    MeasureNumbers.everyLine => 'Every line',
                    MeasureNumbers.everyFifthMeasure => 'Every 5 measures',
                    MeasureNumbers.everyMeasure => 'Every measure',
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _slider(
    String label,
    double share,
    SheetLayout Function(double share) changed,
  ) {
    // In steps of 5%, so that 100% can be found again by hand.
    SheetLayout stepped(double share) => changed((share * 20).round() / 20);
    final percentage = '${(share * 100).round()}%';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text(percentage),
            ],
          ),
          LookSlider(
            label: label,
            value: share,
            min: SheetLayout.smallest,
            max: SheetLayout.largest,
            readout: percentage,
            onChanged: (share) => onChanged(stepped(share)),
            onChangeEnd: (share) => onCommitted(stepped(share)),
          ),
        ],
      ),
    );
  }
}

class const _Heading(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
