import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/widgets/leave_page_warning.dart';
import 'package:score/widgets/unsaved_changes_guards.dart';

class const UnsavedChangesGuard({
  super.key,

  required final bool unsaved,
  required final Widget child,

  /// What the player is asked before leaving. Unsaved is usually something
  /// typed; a page that is still sending something says so in its own words.
  final String title = 'Leave without saving?',
  final String message = 'What you changed here has not been saved.',
  final String stay = 'Keep editing',
}) extends StatefulWidget {
  @override
  State<UnsavedChangesGuard> createState() => _UnsavedChangesGuardState();
}

class _UnsavedChangesGuardState() extends State<UnsavedChangesGuard> {
  VoidCallback? _stopWarning;

  late final UnsavedChangesGuards? _guards =
      GetIt.I.isRegistered<UnsavedChangesGuards>()
      ? GetIt.I<UnsavedChangesGuards>()
      : null;

  @override
  void initState() {
    super.initState();
    _warnWhileUnsaved();
  }

  @override
  void didUpdateWidget(UnsavedChangesGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unsaved != widget.unsaved) _warnWhileUnsaved();
  }

  @override
  void dispose() {
    _stopWarning?.call();
    _guards?.remove(_confirmLeaving);
    super.dispose();
  }

  void _warnWhileUnsaved() {
    _stopWarning?.call();
    _stopWarning = widget.unsaved ? warnBeforeLeavingThePage() : null;
    _guards?.remove(_confirmLeaving);
    if (widget.unsaved) {
      _guards?.add(_confirmLeaving);
    }
  }

  Future<bool> _confirmLeaving() async {
    if (!mounted || !widget.unsaved) {
      return true;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.title),
        content: Text(widget.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(widget.stay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave != true) {
      return false;
    }
    _stopWarning?.call();
    _stopWarning = null;
    _guards?.remove(_confirmLeaving);
    return true;
  }

  Future<void> _askBeforeLeaving() async {
    if (await _confirmLeaving() && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: !widget.unsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askBeforeLeaving();
      },
      child: widget.child,
    );
  }
}
