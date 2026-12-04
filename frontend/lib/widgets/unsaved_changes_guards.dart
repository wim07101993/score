class UnsavedChangesGuards() {
  final List<Future<bool> Function()> _confirmations = [];

  void add(Future<bool> Function() confirmLeaving) =>
      _confirmations.add(confirmLeaving);

  void remove(Future<bool> Function() confirmLeaving) =>
      _confirmations.remove(confirmLeaving);

  Future<bool> mayLeave() async {
    for (final confirmLeaving in [..._confirmations]) {
      if (!await confirmLeaving()) {
        return false;
      }
    }
    return true;
  }
}
