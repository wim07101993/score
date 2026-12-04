import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:score/features/observability/get_it.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GetIt.I.registerLogging();
  await testMain();
}
