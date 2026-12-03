import 'package:flutter/material.dart';

class const ConfirmDeleteButton({
  super.key,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FilledButton(onPressed: onPressed, child: const Text('Delete'));
  }
}
