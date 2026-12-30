import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:score/features/app_update/behaviours/get_newest_release.dart';

class const AboutCard({
  super.key,
}) extends StatefulWidget {
  @override
  State<AboutCard> createState() => _AboutCardState();
}

class _AboutCardState() extends State<AboutCard> {
  final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  bool _checking = false;
  ExceptionOr<String>? _newest;

  Future<void> _check() async {
    setState(() => _checking = true);
    final newest = await GetIt.I<GetNewestRelease>()();
    if (mounted) {
      setState(() {
        _checking = false;
        _newest = newest;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FutureBuilder(
      future: _info,
      builder: (context, snapshot) {
        // A web build reads its version from version.json next to the app;
        // without a network that may not come, and the rest still works.
        final version = snapshot.data?.version ?? '';

        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text('About', style: theme.textTheme.titleMedium),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Version'),
                  subtitle: SelectableText(
                    switch (snapshot) {
                      AsyncSnapshot(hasError: true) => 'Unknown',
                      AsyncSnapshot(hasData: false) => '…',
                      _ => version,
                    },
                  ),
                ),
                ListTile(
                  leading: _checking
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.update),
                  title: const Text('Check for a newer version'),
                  subtitle: Text(switch (_newest) {
                    null => 'Asks GitHub, where the app is released.',
                    Failed() =>
                      'GitHub could not be asked. Try again in a while.',
                    Success(value: final newest) => switch (_compareVersions(
                      newest,
                      version,
                    )) {
                      > 0 => 'Version $newest is out.',
                      < 0 =>
                        'This build is newer than the newest release,'
                            ' $newest.',
                      _ => 'This is the newest version.',
                    },
                  }),
                  enabled: !_checking && snapshot.hasData,
                  onTap: _check,
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Licenses'),
                  subtitle: const Text(
                    'Of the packages the app is made with, and of the'
                    ' instruments it plays with.',
                  ),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Score',
                    applicationVersion: version,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Compares two versions by their numbers, `0.10.2` before `0.11.0`, leaving
/// out what comes after a `-` or a `+`.
int _compareVersions(String a, String b) {
  List<int> numbers(String version) => version
      .split(RegExp('[-+]'))
      .first
      .split('.')
      .map((part) => int.tryParse(part) ?? 0)
      .toList(growable: false);

  final left = numbers(a);
  final right = numbers(b);
  for (var i = 0; i < left.length || i < right.length; i++) {
    final difference =
        (i < left.length ? left[i] : 0) - (i < right.length ? right[i] : 0);
    if (difference != 0) {
      return difference;
    }
  }
  return 0;
}
