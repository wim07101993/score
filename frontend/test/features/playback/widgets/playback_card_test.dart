import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/widgets/playback_card.dart';
import 'package:score/storage/api_exception.dart';

const _violin = Sound(name: 'violin', digest: 'a', size: 2400000, format: 1);
const _piano = Sound(name: 'piano', digest: 'a', size: 13000000, format: 1);
const _keptViolin = KeptSound(name: 'violin', digest: 'a', size: 2400000);
const _keptPiano = KeptSound(name: 'piano', digest: 'a', size: 13000000);

void main() {
  late List<String> done;

  Future<void> show(
    WidgetTester tester,
    SoundsStatus status, {
    bool isOn = false,
    bool isSignedIn = true,
  }) async {
    done = [];
    VoidCallback does(String what) =>
        () => done.add(what);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaybackCard(
            isOn: isOn,
            isSignedIn: isSignedIn,
            status: status,
            onTurnedOn: does('on'),
            onTurnedOff: does('off'),
            onDownload: does('download'),
            onCancel: does('cancel'),
            onLook: does('look'),
          ),
        ),
      ),
    );
  }

  bool canSwitch(WidgetTester tester) =>
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged !=
      null;

  testWidgets('says how large the download is before it starts', (
    tester,
  ) async {
    await show(tester, const SoundsStatus(offered: [_violin, _piano]));

    expect(find.textContaining('downloads 16 MB'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    expect(done, ['on']);
  });

  testWidgets('cannot be turned on where there is nothing to play with', (
    tester,
  ) async {
    await show(tester, const SoundsStatus(offered: []));
    expect(find.textContaining('has no instruments'), findsOneWidget);
    expect(canSwitch(tester), isFalse);

    await show(tester, const SoundsStatus(), isSignedIn: false);
    expect(find.textContaining('Sign in'), findsOneWidget);
    expect(canSwitch(tester), isFalse);
  });

  testWidgets('a server that did not answer can be asked again', (
    tester,
  ) async {
    await show(tester, const SoundsStatus(activity: SoundsActivity.failed));

    await tester.tap(find.text('Try again'));
    expect(done, ['look']);
  });

  testWidgets('shows how far it is, and can be stopped', (tester) async {
    await show(
      tester,
      isOn: true,
      const SoundsStatus(
        activity: SoundsActivity.downloading,
        wanted: [_violin, _piano],
        kept: [_keptViolin],
      ),
    );

    expect(find.textContaining('1 of 2'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(2.4 / 15.4, 1e-9));
    await tester.tap(find.text('Cancel'));
    expect(done, ['cancel']);
  });

  testWidgets('says why it failed', (tester) async {
    await show(
      tester,
      isOn: true,
      const SoundsStatus(
        activity: SoundsActivity.failed,
        failure: NoRoomForSoundsException(),
      ),
    );
    expect(find.textContaining('not enough room'), findsOneWidget);

    await show(
      tester,
      isOn: true,
      SoundsStatus(
        activity: SoundsActivity.failed,
        failure: ApiException.fromSendError(error: 'no network'),
        kept: const [_keptViolin],
      ),
    );
    expect(find.textContaining('could not be reached'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(done, ['download']);
  });

  testWidgets('offers only what changed', (tester) async {
    await show(
      tester,
      isOn: true,
      const SoundsStatus(
        offered: [
          Sound(name: 'violin', digest: 'b', size: 2400000, format: 1),
          _piano,
        ],
        kept: [_keptViolin, _keptPiano],
      ),
    );

    expect(find.textContaining('3 MB'), findsOneWidget);
    await tester.tap(find.text('Download'));
    expect(done, ['download']);
  });

  testWidgets('leaves nothing to do once everything is here', (tester) async {
    await show(
      tester,
      isOn: true,
      const SoundsStatus(
        offered: [_violin, _piano],
        kept: [_keptViolin, _keptPiano],
      ),
    );

    expect(find.byType(TextButton), findsNothing);
    await tester.tap(find.byType(Switch));
    expect(done, ['off']);
  });
}
