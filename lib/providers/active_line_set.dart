import 'package:flutter/foundation.dart';

/// The rows whose own time window covers the current playback position.
///
/// Lyrics are not always one line at a time: a Unison TTML `<p>` may start
/// before the previous one ends (duets, background vocals, phrases that run
/// on), so several rows can be sounding together. This holds all of them,
/// by index into the rendered lyrics.
///
/// It is the highlight source for the list, and it is deliberately separate
/// from the provider's change notifications: position ticks arrive several
/// times a second and the active rows only change at line boundaries, so this
/// notifies only when the membership actually changes. A row listens to it and
/// rebuilds alone, without the list rebuilding.
class ActiveLineSet extends ChangeNotifier {
  ActiveLineSet([Set<int> initial = const <int>{}]) : _value = initial;

  Set<int> _value;

  /// The rows active right now. Immutable; do not modify.
  Set<int> get value => _value;

  bool get isEmpty => _value.isEmpty;

  bool contains(int index) => _value.contains(index);

  /// Replaces the active rows. Notifies listeners only when the membership
  /// changed, so ticking within one line rebuilds nothing.
  void update(Set<int> next) {
    if (setEquals(_value, next)) return;
    _value = next;
    notifyListeners();
  }
}
