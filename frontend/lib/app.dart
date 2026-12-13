import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
// Only for the localizations of the logs screen, which is built on the
// Material inside Flutter rather than on material_ui; see
// features/observability/widgets/logs_page.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as flutter
    show DefaultMaterialLocalizations;
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/app_update/new_version_bar.dart';
import 'package:score/features/observability/errors.dart';
import 'package:score/features/observability/get_it.dart';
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

class _ScoreAppState extends State<ScoreApp> {
  late final Future<SettingsNotifier> _started = _start();

  Future<SettingsNotifier> _start() async {
    final getIt = GetIt.I;
    await getIt.resolveDependencies();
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
            builder: (context, child) => NewVersionBar(child: child!),
          ),
        );
      },
    );
  }
}
