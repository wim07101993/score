import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/settings/widgets/hide_empty_parts_card.dart';

void main() {
  testWidgets('shows what is set, and says what it is changed to', (
    tester,
  ) async {
    final said = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HideEmptyPartsCard(hide: true, onChanged: said.add),
        ),
      ),
    );
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.tap(find.text('Hide empty parts'));
    await tester.pump();

    expect(said, [false]);
  });
}
