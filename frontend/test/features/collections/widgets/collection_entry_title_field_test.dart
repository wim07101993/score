import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/widgets/collection_entry_title_field.dart';

void main() {
  Future<void> pumpField(
    WidgetTester tester,
    String text,
    List<String> submitted, {
    FutureOr<bool> Function()? isWritten,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            CollectionEntryTitleField(
              initialValue: text,
              scoreTitle: 'Autumn Leaves',
              enabled: true,
              onSubmitted: (value) async {
                submitted.add(value);
                return await isWritten?.call() ?? true;
              },
            ),
            const TextField(key: Key('elsewhere')),
          ],
        ),
      ),
    ),
  );

  testWidgets(
    'shows what a sync changed, and does not write the old text back',
    (tester) async {
      final submitted = <String>[];
      await pumpField(tester, 'A', submitted);
      await pumpField(tester, 'B', submitted);

      expect(find.text('B'), findsOneWidget);
      expect(find.text('A'), findsNothing);

      await tester.tap(find.byType(CollectionEntryTitleField));
      await tester.pump();
      await tester.tap(find.byKey(const Key('elsewhere')));
      await tester.pump();

      expect(submitted, isEmpty);
    },
  );

  testWidgets('keeps what the player is typing over what a sync brings in', (
    tester,
  ) async {
    final submitted = <String>[];
    await pumpField(tester, 'A', submitted);
    await tester.enterText(
      find.byType(CollectionEntryTitleField),
      'mine',
    );
    await pumpField(tester, 'B', submitted);

    expect(find.text('mine'), findsOneWidget);

    await tester.tap(find.byKey(const Key('elsewhere')));
    await tester.pump();

    expect(submitted, ['mine']);
  });

  testWidgets('shows what the score is called while it has no title', (
    tester,
  ) async {
    await pumpField(tester, '', []);

    expect(find.text('Autumn Leaves'), findsOneWidget);
  });

  testWidgets('is written once on enter', (tester) async {
    final submitted = <String>[];
    await pumpField(tester, '', submitted);
    await tester.enterText(find.byType(CollectionEntryTitleField), 'mine');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.byKey(const Key('elsewhere')));
    await tester.pump();

    expect(submitted, ['mine']);
  });

  testWidgets('what was not written is written the next time it is left', (
    tester,
  ) async {
    final submitted = <String>[];
    var isWritten = false;
    await pumpField(tester, '', submitted, isWritten: () => isWritten);
    Future<void> enterAndLeave() async {
      await tester.tap(find.byType(CollectionEntryTitleField));
      await tester.pump();
      await tester.tap(find.byKey(const Key('elsewhere')));
      await tester.pump();
    }

    await tester.enterText(find.byType(CollectionEntryTitleField), 'mine');
    await enterAndLeave();
    expect(submitted, ['mine']);

    isWritten = true;
    await enterAndLeave();
    expect(submitted, ['mine', 'mine']);

    await enterAndLeave();
    expect(submitted, hasLength(2), reason: 'it is written now');
  });

  testWidgets('what is being typed is written when the app is put away', (
    tester,
  ) async {
    final submitted = <String>[];
    await pumpField(tester, '', submitted);
    await tester.enterText(find.byType(CollectionEntryTitleField), 'mine');

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(submitted, ['mine']);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(submitted, ['mine']);
  });

  testWidgets('the answer to an earlier write leaves a later one alone', (
    tester,
  ) async {
    final submitted = <String>[];
    final answers = <Completer<bool>>[];
    Future<bool> answer() {
      answers.add(Completer<bool>());
      return answers.last.future;
    }

    await pumpField(tester, '', submitted, isWritten: answer);
    for (final typed in ['one', 'two']) {
      await tester.enterText(find.byType(CollectionEntryTitleField), typed);
      await tester.tap(find.byKey(const Key('elsewhere')));
      await tester.pump();
    }
    expect(submitted, ['one', 'two']);

    answers.first.complete(true);
    await pumpField(tester, 'one', submitted, isWritten: answer);
    expect(find.text('two'), findsOneWidget);

    answers.last.complete(false);
    await tester.pump();
    await tester.tap(find.byType(CollectionEntryTitleField));
    await tester.pump();
    await tester.tap(find.byKey(const Key('elsewhere')));
    await tester.pump();
    expect(submitted, ['one', 'two', 'two']);
  });

  testWidgets('the cursor stays where it is once the text is stored', (
    tester,
  ) async {
    await pumpField(tester, '', []);
    await tester.enterText(find.byType(CollectionEntryTitleField), 'mine');
    await tester.tap(find.byKey(const Key('elsewhere')));
    await tester.pump();
    final controller = tester
        .widget<TextField>(
          find.descendant(
            of: find.byType(CollectionEntryTitleField),
            matching: find.byType(TextField),
          ),
        )
        .controller!;
    const cursor = TextSelection.collapsed(offset: 2);
    controller.selection = cursor;

    await pumpField(tester, 'mine', []);
    expect(controller.selection, cursor);
  });

  testWidgets('a space typed at the end is not taken away', (tester) async {
    final submitted = <String>[];
    await pumpField(tester, '', submitted);
    await tester.enterText(find.byType(CollectionEntryTitleField), 'Les ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await pumpField(tester, 'Les', submitted);

    expect(find.text('Les '), findsOneWidget);
    expect(submitted, ['Les']);
  });

  group('when the answer to a write is lost', () {
    late List<String> submitted;
    late bool isAnswered;

    Future<void> showStored(WidgetTester tester, String text) =>
        pumpField(tester, text, submitted, isWritten: () => isAnswered);

    Future<void> typeAndLeave(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(CollectionEntryTitleField), text);
      await tester.tap(find.byKey(const Key('elsewhere')));
      await tester.pump();
    }

    setUp(() {
      submitted = [];
      isAnswered = false;
    });

    testWidgets('what somebody else makes of it later is kept', (
      tester,
    ) async {
      await showStored(tester, 'A');
      await typeAndLeave(tester, 'B');
      isAnswered = true;
      await showStored(tester, 'B');
      await showStored(tester, 'C');
      expect(find.text('C'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      expect(submitted, ['B']);
    });

    testWidgets('it is kept too when a sync was faster than the answer', (
      tester,
    ) async {
      final answer = Completer<bool>();
      await pumpField(tester, 'A', submitted, isWritten: () => answer.future);
      await typeAndLeave(tester, 'B');
      await showStored(tester, 'B');
      answer.complete(false);
      await tester.pump();
      await showStored(tester, 'C');

      expect(find.text('C'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(submitted, ['B']);
    });

    testWidgets('putting the old text back is written', (tester) async {
      await showStored(tester, 'A');
      await typeAndLeave(tester, 'B');
      isAnswered = true;
      await typeAndLeave(tester, 'A');

      expect(submitted, ['B', 'A']);
    });
  });
}
