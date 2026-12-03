import 'package:flutter/material.dart';

class const OfflineNotice({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'The server cannot be reached. What is here is what this device'
          ' knows; edits are kept and sent as soon as it can be reached again.',
        ),
      ),
    );
  }
}
