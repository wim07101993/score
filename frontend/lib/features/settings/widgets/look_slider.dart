import 'package:material_ui/material_ui.dart';

Key dialKey(String label) => Key('dial-$label');

class const LookSlider({
  super.key,
  required final String label,
  required final double value,
  required final double min,
  required final double max,
  required final String readout,
  required final ValueChanged<double> onChanged,

  final ValueChanged<double>? onChangeEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Slider(
        key: dialKey(label),
        value: value.clamp(min, max),
        min: min,
        max: max,
        label: readout,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}
