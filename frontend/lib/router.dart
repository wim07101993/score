library;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:score/features/auth/widgets/profile_page.dart';
import 'package:score/features/collections/widgets/collection_detail_page.dart';
import 'package:score/features/collections/widgets/collection_score_detail/collection_entry_page.dart';
import 'package:score/features/collections/widgets/collections_page.dart';
import 'package:score/features/collections/widgets/upload_collection/upload_collection_page.dart';
import 'package:score/features/observability/widgets/logs_page.dart';
import 'package:score/features/scores/widgets/new_score/new_score_page.dart';
import 'package:score/features/scores/widgets/score_detail/score_detail_page.dart';
import 'package:score/features/scores/widgets/score_list/scores_page.dart';
import 'package:score/features/sets/widgets/set_detail_page.dart';
import 'package:score/features/sets/widgets/set_score_detail/set_entry_page.dart';
import 'package:score/features/sets/widgets/sets_page.dart';
import 'package:score/features/settings/widgets/developer_options_page.dart';
import 'package:score/features/settings/widgets/settings_page.dart';
import 'package:score/features/settings/widgets/sheet_layout/sheet_layout_page.dart';

part 'router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter() extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    RedirectRoute(path: '/', redirectTo: '/scores'),
    AutoRoute(page: ScoresRoute.page, path: '/scores', initial: true),
    AutoRoute(page: NewScoreRoute.page, path: '/scores/new'),
    _detail(ScoreDetailRoute.page, '/scores/:scoreId'),
    AutoRoute(page: SetsRoute.page, path: '/sets'),
    _detail(SetDetailRoute.page, '/sets/:setId'),
    _detail(SetEntryRoute.page, '/sets/:setId/:entryId'),
    AutoRoute(page: CollectionsRoute.page, path: '/collections'),
    AutoRoute(page: UploadCollectionRoute.page, path: '/collections/upload'),
    _detail(CollectionDetailRoute.page, '/collections/:collectionId'),
    _detail(CollectionEntryRoute.page, '/collections/:collectionId/:entryId'),
    AutoRoute(page: ProfileRoute.page, path: '/profile'),
    AutoRoute(page: SettingsRoute.page, path: '/settings'),
    AutoRoute(page: SheetLayoutRoute.page, path: '/settings/layout'),
    AutoRoute(page: LogsRoute.page, path: '/settings/logs'),
    AutoRoute(page: DeveloperOptionsRoute.page, path: '/settings/developer'),
    RedirectRoute(path: '*', redirectTo: '/scores'),
  ];

  static AutoRoute _detail(PageInfo page, String path) =>
      AutoRoute(page: page, path: path, usesPathAsKey: true);

  DeepLink deepLinkTo(String address) => DeepLink(stackAt(address));

  List<PageRouteInfo> stackAt(String address) {
    final uri = Uri.tryParse(address) ?? _scores;
    final match = matcher.matchUri(currentAddressOf(readable(uri)))?.lastOrNull;
    return match == null
        ? const [ScoresRoute()]
        : stackFor(match.toPageRouteInfo());
  }

  String pathOf(PageRouteInfo route) =>
      UrlState.fromSegments([matcher.buildPathTo(route)!]).url;

  static Uri readable(Uri uri) {
    try {
      uri
        ..pathSegments
        ..queryParameters;
      return uri;
    } on FormatException {
      return _scores;
    }
  }

  static final _scores = Uri(path: '/scores');

  static Uri currentAddressOf(Uri address) {
    final query = address.queryParameters;
    final segments = address.pathSegments
        .where((segment) => segment.isNotEmpty && segment != 'index.html')
        .toList(growable: false);
    final setId = query['set'];
    final collectionId = query['collection'];
    final entryId = query['entry'];
    final scoreId = query['id'];
    const performing = {'isPerforming': 'true'};

    Uri? entryAddress({Map<String, String>? query}) {
      if (entryId == null) {
        return null;
      }
      if (setId != null) {
        return Uri(path: '/sets/$setId/$entryId', queryParameters: query);
      }
      if (collectionId != null) {
        return Uri(
          path: '/collections/$collectionId/$entryId',
          queryParameters: query,
        );
      }
      return null;
    }

    return switch (segments) {
      ['scores', 'detail.html'] => Uri(path: '/scores/${scoreId ?? 'new'}'),
      ['scores', 'perform.html'] =>
        entryAddress(query: performing) ??
            (scoreId != null
                ? Uri(path: '/scores/$scoreId', queryParameters: performing)
                : setId != null
                ? Uri(path: '/sets/$setId')
                : collectionId != null
                ? Uri(path: '/collections/$collectionId')
                : _scores),
      ['scores', final id, 'perform'] =>
        entryAddress(query: performing) ??
            Uri(path: '/scores/$id', queryParameters: performing),
      ['scores', _] => entryAddress() ?? address,
      ['sets', 'detail.html'] => Uri(path: '/sets/${scoreId ?? 'new'}'),
      ['collections', 'detail.html'] => Uri(
        path: '/collections/${scoreId ?? 'new'}',
      ),
      ['profile.html'] => Uri(path: '/profile'),
      ['settings.html'] => Uri(path: '/settings'),
      _ => address,
    };
  }

  @visibleForTesting
  static List<PageRouteInfo> stackFor(PageRouteInfo target) {
    final path = target.rawPathParams;
    return switch (target.routeName) {
      ScoresRoute.name => [target],
      SetsRoute.name || CollectionsRoute.name => [const ScoresRoute(), target],
      SetDetailRoute.name => [const ScoresRoute(), const SetsRoute(), target],
      CollectionDetailRoute.name || UploadCollectionRoute.name => [
        const ScoresRoute(),
        const CollectionsRoute(),
        target,
      ],
      SetEntryRoute.name => [
        const ScoresRoute(),
        const SetsRoute(),
        SetDetailRoute(setId: path['setId'] as String),
        target,
      ],
      CollectionEntryRoute.name => [
        const ScoresRoute(),
        const CollectionsRoute(),
        CollectionDetailRoute(collectionId: path['collectionId'] as String),
        target,
      ],
      _ => [const ScoresRoute(), target],
    };
  }
}
