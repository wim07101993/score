import 'package:get_it/get_it.dart';
import 'package:score/features/links/behaviours/create_link.dart';
import 'package:score/features/links/behaviours/open_link.dart';
import 'package:score/features/links/storage/links_api.dart';
import 'package:score/storage/clients.dart';

extension LinksGetItExtensions on GetIt {
  void registerLinks() {
    registerLazySingletonAsync<LinksApi>(
      () async => LinksApi(clientFactory: await getAsync<ApiClientFactory>()),
    );

    registerFactory(() => CreateLink(monitor: get(), api: get()));
    registerFactory(() => OpenLink(monitor: get(), api: get()));
  }
}
