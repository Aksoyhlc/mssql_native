class TransactionHealth {
  bool _rolledBack = false;
  bool _unknown = false;

  bool get rolledBack => _rolledBack;
  bool get isLost => _rolledBack || _unknown;

  void markRolledBack() => _rolledBack = true;
  void markUnknown() => _unknown = true;

  void ensureUsable() {
    if (_rolledBack) {
      throw StateError(
        'The server rolled this transaction back when an earlier statement '
        'failed, so nothing in it was saved and nothing further can run on '
        'it. Start a new transaction.',
      );
    }
    if (_unknown) {
      throw StateError(
        'An earlier statement failed and the state of this transaction could '
        'not be read back, so nothing further can run on it. Start a new '
        'transaction.',
      );
    }
  }
}
