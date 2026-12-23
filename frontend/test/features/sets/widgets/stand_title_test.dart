import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/widgets/set_score_detail/stand_title.dart';
import 'package:score/features/sets/widgets/set_score_detail/way_through.dart';
import 'package:score/router.dart';

void main() {
  testWidgets('puts a name and a note of several lines on one line each', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            title: StandTitle(
              title: 'Blue Bossa\npage 62',
              way: WayThrough(
                title: 'Friday',
                route: SetDetailRoute(setId: 'friday'),
                position: 1,
                count: 3,
                previous: null,
                next: null,
                note: 'capo 2\n\nsecond verse only',
              ),
              onGo: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Blue Bossa page 62'), findsOneWidget);
    expect(
      find.text('1 of 3 · Friday · capo 2 second verse only'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
