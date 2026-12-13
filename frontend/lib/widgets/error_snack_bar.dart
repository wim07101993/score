import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

SnackBar errorSnackBar(String message) => SnackBar(
  content: Text(message),
  duration: const Duration(seconds: 10),
  persist: false,
  showCloseIcon: true,
  action: SnackBarAction(
    label: 'Copy',
    onPressed: () => Clipboard.setData(ClipboardData(text: message)),
  ),
);
