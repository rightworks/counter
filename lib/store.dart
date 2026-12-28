/// Holds the counters, saves them, and knows how to undo changes.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

typedef Undo = void Function();

/// Called after data has been saved, e.g. to refresh the Home Screen widget.
typedef Publish =
    Future<void> Function(List<Counter> counters, List<CounterGroup> groups);

class CounterStore extends ChangeNotifier {
  static const String countersKey = 'counters';
  static const String groupsKey = 'groups';
  static const String backupPrefix = 'backup';

  CounterStore({DateTime Function()? clock, this.publish, this.colorCount = 8})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Publish? publish;
  final int colorCount;

  final List<Counter> _counters = [];
  final List<CounterGroup> _groups = [];
  SharedPreferences? _prefs;
  Future<void> _queue = Future.value();
  int _lastId = 0;

  bool _loaded = false;
  bool _loadFailed = false;
  bool _saveFailed = false;
  String? _unreadableData;

  List<Counter> get counters => List.unmodifiable(_counters);
  List<CounterGroup> get groups => List.unmodifiable(_groups);
  bool get isEmpty => _counters.isEmpty && _groups.isEmpty;

  /// Nothing may be changed (and so saved over) until this is true.
  bool get loaded => _loaded;

  /// Storage could not be opened at all.
  bool get loadFailed => _loadFailed;
  bool get saveFailed => _saveFailed;

  /// The original text of saved data that could not be fully read.
  String? get unreadableData => _unreadableData;

  Counter? counter(String id) {
    for (final c in _counters) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Counter> countersIn(String? groupId) => [
    for (final c in _counters)
      if (c.groupId == groupId) c,
  ];

  // ─── Persistence ─────────────────────────────────────────────────────────

  Future<void> load() async {
    _loadFailed = false;
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      // Read as Object so that a value of the wrong type does not throw.
      final rawCounters = prefs.get(countersKey);
      final rawGroups = prefs.get(groupsKey);

      final groups = _decode(rawGroups, (json, _) {
        return CounterGroup.fromJson(json);
      });
      final counters = _decode(rawCounters, (json, index) {
        return Counter.fromJson(json, fallbackColor: index % colorCount);
      });

      if (!groups.complete || !counters.complete) {
        // Keep a copy of the originals before anything can overwrite them.
        final stamp = _clock().millisecondsSinceEpoch;
        for (final entry in {
          countersKey: rawCounters,
          groupsKey: rawGroups,
        }.entries) {
          if (entry.value == null) continue;
          final ok = await prefs.setString(
            '$backupPrefix.${entry.key}.$stamp',
            '${entry.value}',
          );
          if (!ok) throw StateError('Could not back up saved data');
        }
        _unreadableData = 'counters: $rawCounters\ngroups: $rawGroups';
      }

      _groups
        ..clear()
        ..addAll(groups.items);
      _counters
        ..clear()
        ..addAll(counters.items);
      // A counter pointing at a missing group would otherwise be invisible.
      final ids = {for (final g in _groups) g.id};
      for (final c in _counters) {
        if (c.groupId != null && !ids.contains(c.groupId)) c.groupId = null;
      }
      _loaded = true;
      _publish();
    } catch (error, stack) {
      _loadFailed = true;
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    }
    notifyListeners();
  }

  /// Reads a saved list, keeping every entry that is still readable.
  ({List<T> items, bool complete}) _decode<T>(
    Object? raw,
    T Function(Map<String, dynamic> json, int index) parse,
  ) {
    if (raw == null) return (items: <T>[], complete: true);
    final items = <T>[];
    var complete = true;
    try {
      final list = jsonDecode(raw as String) as List;
      for (var i = 0; i < list.length; i++) {
        try {
          items.add(parse(list[i] as Map<String, dynamic>, i));
        } catch (_) {
          complete = false;
        }
      }
    } catch (_) {
      complete = false;
    }
    return (items: items, complete: complete);
  }

  void dismissUnreadableData() {
    _unreadableData = null;
    notifyListeners();
  }

  /// Completes when every change made so far has been written.
  Future<void> get saved => _queue;

  void _changed() {
    notifyListeners();
    final prefs = _prefs;
    if (!_loaded || prefs == null) return;
    // Encode now, write in order: a slow earlier write cannot win.
    final counters = jsonEncode([for (final c in _counters) c.toJson()]);
    final groups = jsonEncode([for (final g in _groups) g.toJson()]);
    _queue = _queue.then((_) async {
      var ok = false;
      try {
        ok =
            await prefs.setString(countersKey, counters) &&
            await prefs.setString(groupsKey, groups);
      } catch (_) {
        ok = false;
      }
      if (_saveFailed == ok) {
        _saveFailed = !ok;
        notifyListeners();
      }
    });
    _publish();
  }

  void _publish() {
    final publish = this.publish;
    if (publish == null) return;
    final counters = List<Counter>.of(_counters);
    final groups = List<CounterGroup>.of(_groups);
    _queue = _queue.then((_) async {
      try {
        await publish(counters, groups);
      } catch (_) {
        // The widget is a convenience; failing to refresh it loses nothing.
      }
    });
  }

  String _newId() {
    _lastId = max(_lastId + 1, _clock().microsecondsSinceEpoch);
    return '$_lastId';
  }

  // ─── Counters ────────────────────────────────────────────────────────────

  Counter addCounter(String label, {String? groupId, int? colorIndex}) {
    final counter = Counter(
      id: _newId(),
      label: label,
      groupId: groupId,
      colorIndex: colorIndex ?? _counters.length % colorCount,
    );
    _counters.add(counter);
    _changed();
    return counter;
  }

  void updateCounter(
    Counter counter, {
    required String label,
    required String? groupId,
    required int colorIndex,
  }) {
    counter
      ..label = label
      ..groupId = groupId
      ..colorIndex = colorIndex;
    _changed();
  }

  Undo increment(Counter counter) {
    final time = _clock().toUtc();
    final previous = counter.lastPressed;
    counter
      ..count += 1
      ..allTimeCount += 1
      ..lastPressed = time;
    counter.history.add(time);
    if (counter.history.length > Counter.maxHistory) {
      counter.history.removeAt(0);
    }
    _changed();

    var undone = false;
    return () {
      if (undone || !_counters.contains(counter)) return;
      undone = true;
      final index = counter.history.lastIndexOf(time);
      if (index >= 0) counter.history.removeAt(index);
      counter
        ..count = max(0, counter.count - 1)
        ..allTimeCount = max(0, counter.allTimeCount - 1)
        ..lastPressed = previous;
      _changed();
    };
  }

  /// Sets the count to zero, and the all-time total too if [allTime] is set.
  /// History is kept either way.
  Undo reset(Counter counter, {bool allTime = false}) {
    final count = counter.count;
    final total = allTime ? counter.allTimeCount : 0;
    final last = counter.lastPressed;
    counter
      ..count = 0
      ..lastPressed = null;
    if (allTime) counter.allTimeCount = 0;
    _changed();

    var undone = false;
    return () {
      if (undone || !_counters.contains(counter)) return;
      undone = true;
      // Keep any presses made since the reset.
      counter
        ..count += count
        ..allTimeCount += total
        ..lastPressed ??= last;
      _changed();
    };
  }

  Undo removeCounter(Counter counter) {
    final index = _counters.indexOf(counter);
    if (index < 0) return () {};
    _counters.removeAt(index);
    _changed();
    return () {
      if (_counters.contains(counter)) return;
      if (!_groups.any((g) => g.id == counter.groupId)) counter.groupId = null;
      _counters.insert(min(index, _counters.length), counter);
      _changed();
    };
  }

  /// Moves a counter within its group. Indices are as given by
  /// [ReorderableListView.onReorder].
  void reorderCounters(String? groupId, int oldIndex, int newIndex) {
    final members = countersIn(groupId);
    if (newIndex > oldIndex) newIndex -= 1;
    members.insert(newIndex, members.removeAt(oldIndex));
    var next = 0;
    for (var i = 0; i < _counters.length; i++) {
      if (_counters[i].groupId == groupId) _counters[i] = members[next++];
    }
    _changed();
  }

  // ─── Groups ──────────────────────────────────────────────────────────────

  CounterGroup addGroup(String label) {
    final group = CounterGroup(id: _newId(), label: label);
    _groups.add(group);
    _changed();
    return group;
  }

  void renameGroup(CounterGroup group, String label) {
    group.label = label;
    _changed();
  }

  /// Removes the group; its counters become ungrouped.
  Undo removeGroup(CounterGroup group) {
    final index = _groups.indexOf(group);
    if (index < 0) return () {};
    final members = countersIn(group.id);
    for (final c in members) {
      c.groupId = null;
    }
    _groups.removeAt(index);
    _changed();
    return () {
      if (_groups.contains(group)) return;
      _groups.insert(min(index, _groups.length), group);
      for (final c in members) {
        c.groupId ??= group.id;
      }
      _changed();
    };
  }

  void reorderGroups(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    _groups.insert(newIndex, _groups.removeAt(oldIndex));
    _changed();
  }
}
