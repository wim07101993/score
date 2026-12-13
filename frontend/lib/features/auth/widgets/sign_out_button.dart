import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/behaviours/sign_out.dart';
import 'package:score/widgets/error_snack_bar.dart';

class const SignOutButton({
  super.key,
}) extends StatefulWidget {
  @override
  State<SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState() extends State<SignOutButton> {
  bool _busy = false;

  Future<bool> _confirm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out of this device?'),
        content: const Text(
          'Your sets and collections are taken off this device; the scores '
          'stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _signOut() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await _confirm() || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      switch (await GetIt.I<SignOut>()()) {
        case Success():
          break;
        case Failed(:final reason):
          messenger.showSnackBar(errorSnackBar('$reason'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _signOut,
      icon: const Icon(Icons.logout),
      label: const Text('Sign out'),
    );
  }
}
