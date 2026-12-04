import 'package:get_it/get_it.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/upgrade/behaviours/bring_over_score_documents.dart';
import 'package:score/features/upgrade/behaviours/bring_over_session.dart';
import 'package:score/features/upgrade/behaviours/send_owed_changes.dart';
import 'package:score/features/upgrade/behaviours/take_over_owed_changes.dart';
import 'package:score/features/upgrade/storage/owed_changes_store.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';
import 'package:score/storage/databases.dart';

extension UpgradeGetItExtensions on GetIt {
  void registerUpgrade() {
    registerLazySingletonAsync(() async {
      final databases = await getAsync<Databases>();
      return PreviousVersionStore(
        data: databases.data,
        openDocuments: databases.openPreviousDocuments,
      );
    });
    registerLazySingletonAsync(
      () async => OwedChangesStore(client: (await getAsync<Databases>()).data),
    );
    registerFactory(
      () => TakeOverOwedChanges(monitor: get(), previous: get(), owed: get()),
    );
    registerFactory(
      () => SendOwedChanges(
        monitor: get(),
        owed: get(),
        sets: get(),
        collections: get(),
        logger: logger('Upgrade'),
      ),
    );
    registerFactory(
      () => BringOverScoreDocuments(
        monitor: get(),
        previous: get(),
        documents: get(),
      ),
    );
    registerFactory(
      () => BringOverSession(
        monitor: get(),
        previous: get(),
        manager: get(),
        logger: logger('Upgrade'),
      ),
    );
  }
}
