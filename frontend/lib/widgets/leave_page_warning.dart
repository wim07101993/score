import 'package:flutter/foundation.dart';
import 'package:score/widgets/leave_page_warning_native.dart'
    if (dart.library.js_interop) 'package:score/widgets/leave_page_warning_web.dart';

VoidCallback warnBeforeLeavingThePage() => platformWarnBeforeLeavingThePage();
