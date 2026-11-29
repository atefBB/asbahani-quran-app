/// Reports a background save failure once per key, and re-arms the key after a
/// successful write so a temporary problem does not silence later failures.
class PersistenceErrorReporter {
  PersistenceErrorReporter({required void Function(String message) show})
      : _show = show;

  final void Function(String message) _show;
  final Set<String> _pending = <String>{};

  Future<bool> run(
    String key,
    String message,
    Future<void> Function() write,
  ) async {
    try {
      await write();
      _pending.remove(key);
      return true;
    } catch (_) {
      if (_pending.add(key)) {
        _show(message);
      }
      return false;
    }
  }
}
