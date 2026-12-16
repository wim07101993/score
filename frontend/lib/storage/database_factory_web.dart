import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:sembast_web/sembast_web.dart';

Future<Database> openDatabase(
  String name, {
  // Not needed: each site keeps its own data, see serverDirectory.
  required Uri server,
}) {
  _keepOneRevisionChannel();
  return databaseFactoryWeb.openDatabase(name);
}

const _revisionChannel = 'sembast_web_storage_revision';

const _kept = '__scoreSembastRevisionChannel';

const _nativeConstructor = '__scoreNativeBroadcastChannel';

void _keepOneRevisionChannel() {
  if (!kDebugMode) {
    return;
  }

  var found = globalContext[_nativeConstructor];
  if (!found.isA<JSFunction>()) {
    found = globalContext['BroadcastChannel'];
    if (!found.isA<JSFunction>()) {
      return;
    }
    globalContext[_nativeConstructor] = found;
  }
  final native = found! as JSFunction;

  JSObject channelFor(JSAny? name) {
    if (!name.isA<JSString>() ||
        (name! as JSString).toDart != _revisionChannel) {
      return native.callAsConstructor<JSObject>(name);
    }
    final kept = globalContext[_kept];
    if (kept.isA<JSObject>()) {
      return kept! as JSObject;
    }
    final channel = native.callAsConstructor<JSObject>(name);
    globalContext[_kept] = channel;
    return channel;
  }

  final replacement = channelFor.toJS;
  final prototype = native['prototype'];
  try {
    replacement['prototype'] = prototype;
  } on Object {
    globalContext['BroadcastChannel'] = native;
    return;
  }
  if (!replacement['prototype'].strictEquals(prototype).toDart) {
    globalContext['BroadcastChannel'] = native;
    return;
  }
  globalContext['BroadcastChannel'] = replacement;
}
