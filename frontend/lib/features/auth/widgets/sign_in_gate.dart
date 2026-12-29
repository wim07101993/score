import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/user_info.dart';
import 'package:score/features/auth/widgets/sign_in_button.dart';

/// Asks who is not signed in to do so, and shows [child] once they are.
///
/// The child is only built then, as a page reads what it shows when it opens:
/// built before, it would have looked for it without an account and found
/// nothing.
class const SignInGate({
  super.key,

  /// What signing in is for, such as 'Sign in to open this score.'
  required final String prompt,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<SignInGate> createState() => _SignInGateState();
}

class _SignInGateState() extends State<SignInGate> {
  final _auth = GetIt.I<AuthNotifier>();

  /// Who [SignInGate.child] was opened for. A session can end while something
  /// is being typed, so the page is kept for when the same person is back.
  late UserInfo? _openedFor = _auth.value;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() =>
      setState(() => _openedFor = _auth.value ?? _openedFor);

  @override
  Widget build(BuildContext context) {
    final isSignedOut = _auth.value == null;
    final openedFor = _openedFor;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (openedFor != null)
          Offstage(
            key: ValueKey(openedFor.id),
            offstage: isSignedOut,
            child: ExcludeFocus(excluding: isSignedOut, child: widget.child),
          ),
        if (isSignedOut)
          Scaffold(
            appBar: AppBar(),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.login, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      widget.prompt,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    const SignInButton(),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
