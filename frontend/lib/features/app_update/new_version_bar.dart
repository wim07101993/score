import 'package:material_ui/material_ui.dart';
import 'package:score/features/app_update/app_update.dart';

class const NewVersionBar({
  super.key,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: newVersionReady,
      builder: (context, ready, child) => Column(
        children: [
          Expanded(child: child!),
          if (ready)
            Material(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: const SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('A new version of the app is ready.'),
                      ),
                      TextButton(
                        onPressed: startOnTheNewVersion,
                        child: Text('Reload'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      child: child,
    );
  }
}
