import 'package:score/features/sets/models.dart';

class const SetContext({
  required final ScoreSet set,
  required final int index,
}) {
  SetEntry get entry => set.entries[index];
}
