class const ServerUnreachableException() implements Exception {
  @override
  String toString() =>
      'The server cannot be reached right now. Try again once this device is '
      'online.';
}
