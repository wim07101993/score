import 'package:flutter/foundation.dart';
import 'package:score/features/auth/notifiers/auth_notifier.dart';
import 'package:score/features/sync/behaviours/switch_data_owner.dart';
import 'package:score/features/sync/behaviours/syncer.dart';
import 'package:score/features/upgrade/behaviours/send_owed_changes.dart';

class SyncEngine({
  required final List<Syncer> Function() syncers,
  required final AuthNotifier userInfo,
  required final SwitchDataOwner switchDataOwner,
  required final SendOwedChanges sendOwedChanges,
  required final ValueNotifier<bool> isSyncing,
}) {
  this {
    userInfo.addListener(_onAuthChanged);
  }

  Future<void> sync() async {
    if (isSyncing.value) {
      return;
    }
    isSyncing.value = true;
    try {
      await sendOwedChanges();
      await Future.wait(syncers().map((syncer) async => await syncer()));
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> _onAuthChanged() async {
    final subject = userInfo.value?.id;
    if (subject != null) {
      await switchDataOwner(subject);
    }
    await sync();
  }

  void dispose() {
    userInfo.removeListener(_onAuthChanged);
  }
}
