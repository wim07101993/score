import 'package:auto_route/auto_route.dart';
// The logs screen comes from flutter_fox_logging, which is still built on the
// Material that ships inside Flutter rather than on material_ui, the one the
// rest of the app is built on. The two are separate libraries, so its widgets
// do not see the app's theme: it is given to them here, in their own
// library's terms. Its localizations are given in app.dart, where the dialogs
// it opens can see them too. Both go once the package moves to material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter;
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/theme.dart';

@RoutePage()
class const LogsPage({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => flutter.Theme(
    data: flutter.ThemeData(
      colorScheme: flutter.ColorScheme.fromSeed(
        seedColor: appSeedColor,
        brightness: Theme.of(context).brightness,
      ),
      useMaterial3: true,
    ),
    child: LogsScreen(controller: GetIt.I<LogsController>()),
  );
}
