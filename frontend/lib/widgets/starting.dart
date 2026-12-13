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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      onGenerateInitialRoutes: (initial) => [
        MaterialPageRoute<void>(
          settings: RouteSettings(name: initial),
          builder: _screen,
        ),
      ],
      onGenerateRoute: (settings) =>
          MaterialPageRoute<void>(settings: settings, builder: _screen),
    );
  }
}
