import 'package:behaviour/behaviour.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';

class SetSheetLayout({
  super.monitor,
  required final SettingsStore store,
}) extends Behaviour<SheetLayout, void> {
  @override
  String get description => 'set sheet layout';

  @override
  Future<void> action(SheetLayout input, BehaviourTrack? track) =>
      store.write(sheetLayoutKey, sheetLayoutToStore(input));
}
