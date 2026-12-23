import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/config.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/authentication_details.dart';
import 'package:score/features/auth/widgets/copy_button.dart';
import 'package:score/features/auth/widgets/property.dart';
import 'package:score/features/observability/widgets/logs_button.dart';
import 'package:score/widgets/json_view.dart';

@RoutePage()
class const DeveloperOptionsPage({
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer options'),
        actions: const [LogsButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const DeploymentSettings(),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ValueListenableBuilder(
                valueListenable: GetIt.I<AuthNotifier>(),
                builder: (context, user, _) =>
                    AuthenticationDetails(user: user),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const DeploymentSettings({
  super.key,
}) extends StatefulWidget {
  @override
  State<DeploymentSettings> createState() => _DeploymentSettingsState();
}

class _DeploymentSettingsState() extends State<DeploymentSettings> {
  // The file as it was deployed rather than Config as it was read, so that
  // a setting the app ignores, or misspelt, shows too.
  final Future<String> _deployed = rootBundle.loadString(Config.deployedAsset);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final platform = kIsWeb
        ? 'Web, on ${defaultTargetPlatform.name}'
        : defaultTargetPlatform.name;
    const build = kReleaseMode
        ? 'Release'
        : kProfileMode
        ? 'Profile'
        : 'Debug';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                'Deployment settings',
                style: theme.textTheme.titleMedium,
              ),
            ),
            Property(name: 'Platform', value: platform),
            const Property(name: 'Build', value: build),
            FutureBuilder(
              future: _deployed,
              builder: (context, snapshot) {
                final text = snapshot.data ?? '';
                Object? json;
                String? notJson;
                if (snapshot.hasData) {
                  try {
                    json = jsonDecode(text);
                  } on FormatException catch (error) {
                    notJson = 'Not JSON: ${error.message}\n\n$text';
                  }
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      dense: true,
                      title: const Text(Config.deployedAsset),
                      trailing: CopyButton(value: text),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: switch (snapshot) {
                        AsyncSnapshot(:final error?) => SelectableText(
                          'Could not be read: $error',
                        ),
                        AsyncSnapshot(hasData: false) =>
                          const LinearProgressIndicator(),
                        _ =>
                          notJson != null
                              ? SelectableText(notJson)
                              : JsonView(json: json),
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
