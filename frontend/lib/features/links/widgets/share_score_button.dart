import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/config.dart';
import 'package:score/features/links/behaviours/create_link.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/links/widgets/link_dialog.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/widgets/error_snack_bar.dart';

/// Handing a score to somebody who is not a viewer: makes a link that opens
/// this one score for whoever has it, for as long as is chosen here, and shows
/// it to be passed on.
///
/// Choosing how long is all there is to it, and the link is made at once, the
/// way everything else is written as it is changed. Every time makes a link of
/// its own, so the one handed to the singer and the one handed to the dep run
/// out separately.
class const ShareScoreButton({
  super.key,
  required final Score score,
}) extends StatelessWidget {
  Future<void> share(BuildContext context, LinkLifetime lifetime) async {
    final result = await GetIt.I<CreateLink>()(
      CreateLinkParams(scoreId: score.id, lifetime: lifetime),
    );
    if (!context.mounted) {
      return;
    }
    switch (result) {
      case Success(value: final link):
        await showDialog<void>(
          context: context,
          builder: (context) => LinkDialog(
            link: link,
            address: link.addressIn(GetIt.I<Config>().webApp),
          ),
        );
      case Failed(:final reason):
        ScaffoldMessenger.of(context).showSnackBar(
          errorSnackBar('A link could not be made: $reason'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      builder: (context, menu, _) => OutlinedButton.icon(
        icon: const Icon(Icons.link),
        label: const Text('Share a link'),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
      menuChildren: [
        for (final lifetime in LinkLifetime.values)
          MenuItemButton(
            onPressed: () => share(context, lifetime),
            child: Text('That works for ${lifetime.label}'),
          ),
      ],
    );
  }
}
