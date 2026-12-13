import 'package:auto_route/auto_route.dart';
import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

// The logs screen is built on the Material inside Flutter rather than on
// material_ui; app.dart gives it, and the detail screens it opens, that
// library's theme and localizations.
@RoutePage()
class const LogsPage({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      LogsScreen(controller: GetIt.I<LogsController>());
}
