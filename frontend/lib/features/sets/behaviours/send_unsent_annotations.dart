import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/sets/storage/sets_api.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/storage/api_exception.dart';

/// Sends what was drawn on the sets to the server, and tries again by itself
/// for as long as the server cannot be reached.
///
/// It fails only when the server refuses something, which stays on the device:
/// it is sent again with the next stroke, or by the next sync.
///
/// There is one of it, as two at once could leave the older strokes on the
/// server.
class SendUnsentAnnotations({
  super.monitor,
  required final SetsApi api,
  required final SetsDatabase db,
  required final DataOwnerStore owners,
  required final AuthNotifier authNotifier,
  required final Logger logger,
  final Duration retryDelay = const Duration(seconds: 30),
}) extends BehaviourWithoutInput<void> {
  static const _retriedStatuses = {401, 408, 429};

  Future<void> _last = Future.value();
  Timer? _retry;
  bool _isDisposed = false;

  @override
  String get description => 'send unsent annotations';

  @override
  Future<void> action(BehaviourTrack? track) {
    final sending = _last.then((_) => _sendAll());
    _last = sending.then((_) {}, onError: (_, _) {});
    return sending;
  }

  void dispose() {
    _isDisposed = true;
    _retry?.cancel();
  }

  Future<void> _sendAll() async {
    _retry?.cancel();
    ApiException? refusal;
    for (final unsent in await db.getUnsentAnnotations()) {
      if (_isDisposed || !await _isOwnerSignedIn()) {
        return;
      }
      try {
        await _send(unsent.setId, unsent.entryId);
      } on ApiException catch (error) {
        final status = error.statusCode;
        if (status == null ||
            status >= 500 ||
            _retriedStatuses.contains(status)) {
          _retryLater(error);
          break;
        }
        refusal ??= error;
      } on Exception catch (error) {
        // Signing in again did not work out, which takes a network too.
        _retryLater(error);
        break;
      }
    }
    if (refusal != null) {
      throw refusal;
    }
  }

  Future<void> _send(String setId, String entryId) async {
    final set = await api.getSet(setId);
    // Only read now: more can have been drawn while the set was fetched.
    final unsent = await db.getUnsentAnnotationsOf(entryId);
    if (unsent == null) {
      return;
    }
    final entry = set?.entries
        .where((entry) => entry.id == entryId)
        .firstOrNull;
    if (entry == null || entry.scoreId != unsent.scoreId) {
      logger.info(
        'what was drawn on entry $entryId is dropped, as the music it was '
        'drawn on is no longer in the set',
      );
      await db.removeUnsentAnnotationsOf(entryId);
      return;
    }
    final saved = await api.putEntryAnnotations(
      setId,
      entryId,
      unsent.applyTo(entry.strokes),
    );
    await db.settleAnnotations(unsent, onServer: saved);
  }

  /// Whether who is signed in is who drew it. For a moment after somebody else
  /// signs in, what is on the device is not theirs yet.
  Future<bool> _isOwnerSignedIn() async {
    final user = authNotifier.value?.id;
    final owner = await owners.owner();
    return user != null && (owner == null || owner == user);
  }

  void _retryLater(Exception reason) {
    logger.fine('what was drawn is not sent yet', reason);
    if (!_isDisposed) {
      _retry?.cancel();
      _retry = Timer(retryDelay, () => unawaited(Future(call)));
    }
  }
}
