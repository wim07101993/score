import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/scores/widgets/new_score/new_score_body.dart';
import 'package:score/features/scores/widgets/new_score/score_upload_is_for_editors.dart';
import 'package:score/router.dart';

@RoutePage()
class const NewScorePage({
  super.key,
}) extends StatelessWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to upload scores.', child: this);

  @override
  Widget build(BuildContext context) {
    final user = GetIt.I<AuthNotifier>();
    return Scaffold(
      appBar: AppBar(title: const Text('Upload scores')),
      body: ListenableBuilder(
        listenable: user,
        builder: (context, _) => user.value?.isScoreEditor == true
            ? NewScoreBody(
                onUploadedOne: (scoreId) => context.router.replace(
                  ScoreDetailRoute(scoreId: scoreId),
                ),
                onFinished: () => context.router.navigate(const ScoresRoute()),
              )
            : const ScoreUploadIsForEditors(),
      ),
    );
  }
}
