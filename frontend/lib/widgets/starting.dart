import 'package:material_ui/material_ui.dart';

class const Starting({
  super.key,
  required final ThemeData theme,
  required final ThemeData darkTheme,

  final ThemeMode themeMode = ThemeMode.system,

  final Object? failure,
}) extends StatelessWidget {
  Widget _screen(BuildContext context) {
    return Scaffold(
      body: Center(
        child: failure == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 40),
                    const SizedBox(height: 12),
                    const Text('The app could not start.'),
                    const SizedBox(height: 8),
                    Text('$failure', textAlign: TextAlign.center),
                  ],
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Built rather than routed to: an app with no home, routes or route
    // generator has no Navigator, and that is the point. On the web a Navigator
    // asks the engine for single-entry browser history, and the app's router
    // asks for multi-entry history a moment later. Switching takes the
    // single-entry history down by going back one entry in the browser, which
    // raced the router's redirect away from `/` and could go back one entry
    // too far: off the app, to whatever site the player came from. With no
    // Navigator here, no history is chosen until the router chooses it, and
    // nothing has to be taken down. It also leaves the address alone: there is
    // no route here for a deep link to be read as.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      builder: (context, _) => _screen(context),
    );
  }
}
