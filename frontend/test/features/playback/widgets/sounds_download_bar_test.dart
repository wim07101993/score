import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/widgets/sounds_download_bar.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';

import '../../../test_auth.dart';
import '../../../test_stores.dart';
import '../test_sounds.dart';

void main() {
  late Completer<void> hold;
  late SoundsDownload download;
  late ValueNotifier<bool> isShownBySystem;

  Future<void> until(bool Function(SoundsActivity) isSo) async {
    for (var i = 0; i < 200 && !isSo(download.value.activity); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(isSo(download.value.activity), isTrue);
  }

  Future<void> show(WidgetTester tester) async {
    hold = Completer();
    isShownBySystem = ValueNotifier(false);
    await tester.runAsync(() async {
      final stores = await Stores.inMemory();
      await stores.settings.write('playback', 'true');
      final settings = SettingsNotifier(store: stores.settings);
      await settings.ready;
      final server = TestSoundsServer()
        ..put('violin')
        ..put('flute')
        ..hold = hold.future;
      final kept = InMemoryKeptSounds();
      download = SoundsDownload(
        api: server.api,
        kept: kept,
        fetcher: OpenAppSoundFetcher(api: server.api, kept: kept),
        settings: settings,
        store: stores.settings,
        userInfo: await signedIn(),
        logger: Logger.detached('test'),
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => SoundsDownloadBar(
          download: download,
          isShownBySystem: isShownBySystem,
          child: child!,
        ),
        home: const Text('a page'),
      ),
    );
    expect(find.textContaining('Downloading'), findsNothing);
    await tester.runAsync(() async {
      unawaited(download.download());
      await until((activity) => activity == SoundsActivity.downloading);
    });
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.runAsync(() async {
      hold.complete();
      await until((activity) => activity != SoundsActivity.downloading);
    });
    await tester.pump();
  }

  testWidgets('is there under a page for as long as it takes', (tester) async {
    await show(tester);
    expect(find.textContaining('0 of 2'), findsOneWidget);
    expect(find.text('a page'), findsOneWidget);

    await finish(tester);
    expect(find.textContaining('Downloading'), findsNothing);
  });

  testWidgets('hiding it does not stop the download', (tester) async {
    await show(tester);
    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(find.textContaining('Downloading'), findsNothing);
    expect(download.value.activity, SoundsActivity.downloading);

    await finish(tester);
    expect(download.value.kept, hasLength(2));
  });

  testWidgets('cancel stops it', (tester) async {
    await show(tester);
    await tester.tap(find.text('Cancel'));
    await finish(tester);

    expect(download.value.activity, SoundsActivity.stopped);
    expect(find.textContaining('Downloading'), findsNothing);
  });

  testWidgets('is left out where the system shows it', (tester) async {
    await show(tester);
    isShownBySystem.value = true;
    await tester.pump();

    expect(find.textContaining('Downloading'), findsNothing);
    await finish(tester);
  });
}
