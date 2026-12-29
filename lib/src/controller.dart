part of '../stack_chime.dart';

class _Entry {
  _Entry(this.id, this.chime);

  final String id;
  Chime chime;
  Duration? left;
  Timer? timer;
  Stopwatch? watch;
}

/// Why no toast is timing out right now.
enum _Hold { detached, touch, hover, focus, open, background, assistive, code }

/// Shows, updates and dismisses toasts.
///
/// Get the nearest one with `StackChime.of(context)`, or create your own, pass it to [StackChime], and use it without
/// a context. Dispose one that you created.
class StackChimeController extends ChangeNotifier {
  /// Creates a controller. Toasts shown before a [StackChime] uses it wait until one does.
  StackChimeController({@visibleForTesting Stopwatch Function()? stopwatch}) : _stopwatch = stopwatch ?? Stopwatch.new;

  final Stopwatch Function() _stopwatch;
  final _active = <_Entry>[];
  final _queue = Queue<_Entry>();
  final _holds = {_Hold.detached};
  StackChimeOptions _options = const StackChimeOptions();
  bool _expanded = false;
  bool _disposed = false;
  int _next = 0;

  /// The toasts on screen, oldest first.
  List<Chime> get visible => [for (final entry in _active) entry.chime];

  /// How many toasts are waiting for a place.
  int get queued => _queue.length;

  /// Whether the stack is open as a list.
  bool get isExpanded => _expanded;

  /// Whether no toast is timing out, because someone is using the stack or you called [pause].
  bool get isPaused => _holds.isNotEmpty;

  /// Whether the toast is on screen or waiting.
  bool contains(String id) => _find(id) != null;

  /// Shows [chime] and returns its id. If a toast with that id is already here, it changes in place.
  String show(Chime chime) {
    assert(!_disposed, 'This StackChimeController was disposed.');
    final id = chime.id ?? 'chime-${_next++}';
    if (_disposed || update(id, chime)) return id;
    _queue.add(_Entry(id, chime));
    _fill();
    while (_queue.length > _options.maxQueued && !_holds.contains(_Hold.detached)) {
      _gone(_queue.removeFirst(), ChimeDismissReason.overflow);
    }
    notifyListeners();
    return id;
  }

  /// Changes a toast in place and starts its time again. Returns false if it has already gone.
  bool update(String id, Chime chime) {
    final entry = _find(id);
    if (entry == null) return false;
    entry.chime = chime;
    if (_active.contains(entry)) {
      _stop(entry);
      entry.left = _timeFor(chime);
      _start(entry);
    }
    notifyListeners();
    return true;
  }

  /// Follows [future] with one toast: [loading] at first, then [success] or [failure] in the same place.
  ///
  /// Returns the future's own result, and passes its error on.
  Future<T> track<T>(
    Future<T> future, {
    required Chime loading,
    required Chime Function(T value) success,
    required Chime Function(Object error) failure,
  }) async {
    final id = show(loading.copyWith(kind: ChimeKind.loading));
    try {
      final value = await future;
      if (!_disposed) show(success(value).copyWith(id: id));
      return value;
    } catch (error) {
      if (!_disposed) show(failure(error).copyWith(id: id));
      rethrow;
    }
  }

  /// Dismisses one toast, on screen or waiting.
  void dismiss(String id) => _remove(id, ChimeDismissReason.code);

  /// Dismisses every toast, on screen and waiting.
  void dismissAll() {
    final all = [..._active, ..._queue];
    if (all.isEmpty) return;
    _active.clear();
    _queue.clear();
    _expanded = false;
    _holds.remove(_Hold.open);
    for (final entry in all) {
      _gone(entry, ChimeDismissReason.code);
    }
    notifyListeners();
  }

  /// Opens the stack as a list. Nothing times out while it is open.
  void expand() => _setExpanded(true);

  /// Closes the list back into a stack.
  void collapse() => _setExpanded(false);

  /// Stops every toast from timing out until [resume].
  void pause() => _hold(_Hold.code, true);

  /// Lets toasts time out again.
  void resume() => _hold(_Hold.code, false);

  @override
  void dispose() {
    _disposed = true;
    for (final entry in _active) {
      _stop(entry);
    }
    _active.clear();
    _queue.clear();
    super.dispose();
  }

  _Entry? _find(String id) {
    for (final entry in _active) {
      if (entry.id == id) return entry;
    }
    for (final entry in _queue) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  Duration? _timeFor(Chime chime) => chime.persistent || chime.kind == ChimeKind.loading
      ? null
      : chime.duration ?? (chime.action == null ? _options.duration : _options.actionDuration);

  /// The one that shows the toasts. A new one takes over before the old one is disposed.
  Object? _host;

  void _attach(Object host, StackChimeOptions options) {
    _host = host;
    _options = options;
    _holds.remove(_Hold.detached);
    _fill();
    _active.forEach(_start);
  }

  void _detach(Object host) {
    if (_disposed || _host != host) return;
    _host = null;
    _holds
      ..clear()
      ..add(_Hold.detached);
    _expanded = false;
    _active.forEach(_stop);
  }

  void _fill() {
    if (_holds.contains(_Hold.detached)) return;
    while (_queue.isNotEmpty) {
      if (_active.length >= _options.maxVisible) {
        // With a screen reader on nothing times out, so one that would have goes to make room for the news.
        final oldest = _options.overflow == ChimeOverflow.dropOldest
            ? 0
            : _holds.contains(_Hold.assistive)
                ? _active.indexWhere((entry) => entry.left != null && entry.chime.action == null)
                : -1;
        if (oldest < 0) return;
        _gone(_active.removeAt(oldest), ChimeDismissReason.overflow);
      }
      final entry = _queue.removeFirst();
      entry.left = _timeFor(entry.chime);
      _active.add(entry);
      _start(entry);
      (entry.chime.haptic ?? _options.haptic)._play();
      _options.onShown?.call(entry.id, entry.chime);
    }
  }

  void _start(_Entry entry) {
    final left = entry.left;
    if (left == null || entry.timer != null || _holds.isNotEmpty) return;
    entry.watch = _stopwatch()..start();
    entry.timer = Timer(left, () => _remove(entry.id, ChimeDismissReason.timeout));
  }

  void _stop(_Entry entry) {
    if (entry.timer == null) return;
    entry.timer!.cancel();
    entry.timer = null;
    // Someone was just using it, so it never vanishes the moment they let go.
    final left = entry.left! - entry.watch!.elapsed;
    entry.left = left < const Duration(seconds: 1) ? const Duration(seconds: 1) : left;
  }

  void _hold(_Hold why, bool on) {
    if (_disposed || !(on ? _holds.add(why) : _holds.remove(why))) return;
    _active.forEach(on ? _stop : _start);
  }

  void _setExpanded(bool open) {
    if (_disposed || _expanded == open || (open && _active.length < 2)) return;
    _expanded = open;
    _hold(_Hold.open, open);
    notifyListeners();
  }

  void _remove(String id, ChimeDismissReason why) {
    final entry = _find(id);
    if (entry == null) return;
    _active.remove(entry);
    _queue.remove(entry);
    _fill();
    if (_active.length < 2 && _expanded) {
      _expanded = false;
      _hold(_Hold.open, false);
    }
    _gone(entry, why);
    if (!_disposed) notifyListeners();
  }

  void _gone(_Entry entry, ChimeDismissReason why) {
    _stop(entry);
    entry.chime.onDismissed?.call(why);
    _options.onDismissed?.call(entry.id, entry.chime, why);
  }
}
