import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
// The logs screen comes from flutter_fox_logging, which is still built on the
// Material inside Flutter rather than on material_ui, the one the rest of the
// app is built on. The two are separate libraries, so its widgets see neither
// the app's theme nor its localizations unless they are given in that
// library's terms, which is all this import is for. Given above the
// navigator, so the detail screens it pushes as routes of their own get them
// too. Both go once the package moves to material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter;
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/app_update/new_version_bar.dart';
import 'package:score/features/observability/errors.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/playback/sound_fetcher.dart';
import 'package:score/features/playback/sound_licences.dart';
import 'package:score/features/playback/sounds_download.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/widgets/sounds_download_bar.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/storage/theme_hint.dart';
import 'package:score/get_it.dart';
import 'package:score/router.dart';
import 'package:score/theme.dart';
import 'package:score/widgets/starting.dart';
import 'package:score/widgets/unsaved_changes_guards.dart';

void run() {
  usePathUrlStrategy();

  final initialRoute = WidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .defaultRouteName;

  final _ = GetIt.I.get<LogsController>();
  catchUncaughtErrors(
    flutterErrors: GetIt.I.logger('flutter-error'),
    platformErrors: GetIt.I.logger('platform-error'),
  );

  GetIt.I.logger('run').info('starting app');

  runApp(ScoreApp(initialRoute: initialRoute));
}

class const ScoreApp({
  super.key,
  final String? initialRoute,
}) extends StatefulWidget {
  @override
  State<ScoreApp> createState() => _ScoreAppState();
}

class _ScoreAppState() extends State<ScoreApp> {
  late final Future<SettingsNotifier> _started = _start();

  Future<SettingsNotifier> _start() async {
    final getIt = GetIt.I;
    await getIt.resolveDependencies();
    LicenseRegistry.addLicense(() => licencesOf(getIt<KeptSounds>()));
    LicenseRegistry.addLicense(xiphLicence);
    return getIt<SettingsNotifier>();
  }

  Widget _starting({Object? failure}) => Starting(
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    themeMode: rememberedThemeMode(),
    failure: failure,
  );

  late final _router = GetIt.I<AppRouter>();

  late final _routerConfig = _router.config(
    // `/` is never a page: index.html writes it as `/scores` before the app
    // starts, and the router redirects it there. But until the first link has
    // been built, which the router waits a moment for, its stack is empty and
    // would be reported as `/` — a different address from the one in the
    // browser, so pushed as a new entry, with `/scores` pushed on top of it
    // once the link is in. Back from the scores then landed on `/`, was sent
    // to the scores again, and could never leave the app. Not reporting `/`
    // at all leaves only the real page to report, and it replaces the address
    // it is already at.
    neglectWhen: (location) => location == '/',
    deepLinkTransformer: (uri) => SynchronousFuture(AppRouter.readable(uri)),
    deepLinkBuilder: (link) async {
      if (!link.initial && !await GetIt.I<UnsavedChangesGuards>().mayLeave()) {
        return DeepLink.none;
      }
      return _router.deepLinkTo(
        link.initial ? widget.initialRoute ?? link.path : '${link.uri}',
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SettingsNotifier>(
      future: _started,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _starting(failure: snapshot.error);
        }
        final settings = snapshot.data;
        if (settings == null) {
          return _starting();
        }

        return ValueListenableBuilder(
          valueListenable: settings,
          builder: (context, settings, _) => MaterialApp.router(
            title: 'Score',
            debugShowCheckedModeBanner: false,
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: settings.themeMode,
            routerConfig: _routerConfig,
            localizationsDelegates: const [
              flutter.DefaultMaterialLocalizations.delegate,
            ],
            builder: (context, child) => flutter.Theme(
              data: flutter.ThemeData(
                colorScheme: flutter.ColorScheme.fromSeed(
                  seedColor: appSeedColor,
                  brightness: Theme.of(context).brightness,
                ),
                useMaterial3: true,
              ),
              // That theme also sets the icon theme and the selection style,
              // which belong to the widgets both libraries share: the app's
              // own are put back underneath, so it reaches the logs and
              // nothing else.
              child: Theme(
                data: Theme.of(context),
                child: NewVersionBar(
                  child: SoundsDownloadBar(
                    download: GetIt.I<SoundsDownload>(),
                    isShownBySystem: GetIt.I<SoundFetcher>().isShownBySystem,
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
