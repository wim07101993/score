import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/widgets/sign_in_gate.dart';
import 'package:score/features/collections/widgets/upload_collection/upload_collection_body.dart';
import 'package:score/features/scores/widgets/new_score/score_upload_is_for_editors.dart';
import 'package:score/router.dart';

/// Uploading a book as a collection. It asks for both roles: uploading a score
/// is an editor's, and a collection is a viewer's, since that is what the
/// server asks of whoever writes one.
@RoutePage()
class const UploadCollectionPage({
  super.key,
}) extends StatelessWidget implements AutoRouteWrapper {
  @override
  Widget wrappedRoute(BuildContext context) =>
      SignInGate(prompt: 'Sign in to upload a collection.', child: this);

  @override
  Widget build(BuildContext context) {
    final user = GetIt.I<AuthNotifier>();
    return Scaffold(
      appBar: AppBar(title: const Text('Upload a collection')),
      body: ListenableBuilder(
        listenable: user,
        builder: (context, _) => switch (user.value) {
          final user? when user.isScoreEditor && user.isScoreViewer =>
            UploadCollectionBody(
              onFinished: (collectionId) => context.router.replace(
                CollectionDetailRoute(collectionId: collectionId),
              ),
            ),
          final user? when user.isScoreEditor => const Center(
            child: Text('Collections are for score viewers.'),
          ),
          _ => const ScoreUploadIsForEditors(),
        },
      ),
    );
  }
}
