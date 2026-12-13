import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/sets/widgets/set_score_detail/next_score_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/previous_score_button.dart';
import 'package:score/features/sets/widgets/set_score_detail/way_through.dart';

class const StandTitle({
  super.key,
  required final String title,
  required final WayThrough way,
  required final void Function(PageRouteInfo route) onGo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final previous = way.previous;
    final next = way.next;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PreviousScoreButton(
          onPressed: previous == null ? null : () => onGo(previous),
        ),
        Flexible(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.router.push(way.route),
            child: Tooltip(
              message: 'Open the set',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, overflow: TextOverflow.ellipsis),
                    Text(
                      [
                        '${way.position} of ${way.count}',
                        way.title,
                        if (way.note.isNotEmpty) way.note,
                      ].join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        NextScoreButton(
          onPressed: next == null ? null : () => onGo(next),
        ),
      ],
    );
  }
}
