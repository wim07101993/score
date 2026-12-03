import 'package:auto_route/auto_route.dart';

class const WayThrough({
  required final String title,
  required final PageRouteInfo route,

  required final int position,
  required final int count,

  required final PageRouteInfo? previous,
  required final PageRouteInfo? next,

  required final String note,
});
