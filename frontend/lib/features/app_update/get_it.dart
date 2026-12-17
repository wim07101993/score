import 'package:get_it/get_it.dart';
import 'package:score/features/app_update/behaviours/get_newest_release.dart';

extension AppUpdateGetItExtensions on GetIt {
  void registerAppUpdate() {
    registerFactory(() => GetNewestRelease(monitor: get(), httpClient: get()));
  }
}
