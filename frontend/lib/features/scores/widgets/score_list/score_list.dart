import 'package:material_ui/material_ui.dart';
import 'package:score/features/collections/widgets/add_score_to_collection_button.dart';
import 'package:score/features/scores/filters.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/widgets/favourite_score_button.dart';
import 'package:score/features/scores/widgets/score_list/score_card.dart';
import 'package:score/features/sets/widgets/add_score_to_set_button.dart';

class const ScoreList({
  super.key,
  required final ScoreFilter filter,
  required final List<Score> scores,
  required final void Function(Score score) onScoreTapped,
  required final String empty,

  /// What a score is called in this list, when that is not its own title.
  final String? Function(Score score)? otherTitleOf,
  final String? Function(Score score)? noteOf,
  final List<Widget> header = const [],
  final List<Widget> footer = const [],
}) extends StatefulWidget {
  @override
  State<ScoreList> createState() => _ScoreListState();
}

class _ScoreListState() extends State<ScoreList> {
  List<Score> filteredScores = [];

  @override
  void initState() {
    super.initState();
    widget.filter.addListener(_onFilterChanged);
    filteredScores = _filter();
  }

  @override
  void didUpdateWidget(covariant ScoreList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) {
      oldWidget.filter.removeListener(_onFilterChanged);
      widget.filter.addListener(_onFilterChanged);
    }
    filteredScores = _filter();
  }

  @override
  void dispose() {
    widget.filter.removeListener(_onFilterChanged);
    super.dispose();
  }

  void _onFilterChanged() => setState(() => filteredScores = _filter());

  List<Score> _filter() {
    return widget.scores
        .where(
          (score) => widget.filter(
            score,
            otherTitle: widget.otherTitleOf?.call(score),
          ),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    final footer = widget.footer;
    final body = filteredScores.isEmpty ? 1 : filteredScores.length;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: header.length + body + footer.length,
      itemBuilder: (context, index) {
        if (index < header.length) {
          return header[index];
        }
        final inBody = index - header.length;
        if (inBody >= body) {
          return footer[inBody - body];
        }
        if (filteredScores.isEmpty) {
          return _nothing(context);
        }
        final score = filteredScores[inBody];
        return ScoreCard(
          score: score,
          otherTitle: widget.otherTitleOf?.call(score),
          note: widget.noteOf?.call(score),
          onTap: () => widget.onScoreTapped(score),
          trailing: [
            FavouriteScoreButton(score: score),
            AddScoreToCollectionButton(scoreId: score.id),
            AddScoreToSetButton(scoreId: score.id),
          ],
        );
      },
    );
  }

  Widget _nothing(BuildContext context) {
    if (widget.scores.isEmpty && widget.empty.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 16),
      child: Text(
        widget.scores.isEmpty ? widget.empty : 'Nothing here matches that.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}
