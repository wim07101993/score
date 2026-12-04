import 'package:score/features/auth/tab_lock_native.dart'
    if (dart.library.js_interop) 'package:score/features/auth/tab_lock_web.dart';

Future<T> underTabLock<T>(String name, Future<T> Function() body) =>
    platformUnderTabLock(name, body);
