import 'dart:convert';

import 'package:counter/history_page.dart';
import 'package:counter/store.dart';
import 'package:counter/time_format.dart';
import 'package:counter/widget_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var now = DateTime.utc(2026, 12, 27, 12);

  Future<CounterStore> open([Map<String, Object> data = const {}]) async {
    SharedPreferences.setMockInitialValues(data);
    final store = CounterStore(clock: () => now);
    await store.load();
    return store;
  }

  setUp(() => now = DateTime.utc(2026, 12, 27, 12));

  test('reads data saved by the first version', () async {
    final store = await open({
      'counters': jsonEncode([
        {
          'id': '1',
          'label': 'Water',
          'groupId': null,
          'count': 3,
          'allTimeCount': 9,
          'lastPressed': '2026-12-27T09:30:00.000',
        },
      ]),
    });
    final water = store.counters.single;
    expect(water.count, 3);
    expect(water.allTimeCount, 9);
    expect(water.lastPressed!.isUtc, isTrue);
    expect(water.lastPressed, DateTime(2026, 12, 27, 9, 30).toUtc());
    expect(water.history, isEmpty);
    expect(store.unreadableData, isNull);
  });

  test('changes survive a restart, with times saved in UTC', () async {
    final store = await open();
    final group = store.addGroup('Health');
    final water = store.addCounter('Water', groupId: group.id);
    store.increment(water);
    await store.saved;

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('counters'), contains('2026-12-27T12:00:00.000Z'));

    final again = CounterStore(clock: () => now);
    await again.load();
    expect(again.groups.single.label, 'Health');
    expect(again.counters.single.count, 1);
    expect(again.counters.single.history, [now]);
  });

  test('unreadable data is backed up, not lost', () async {
    final store = await open({'counters': 'not json'});
    expect(store.unreadableData, contains('not json'));
    store.addCounter('New');
    await store.saved;

    final prefs = await SharedPreferences.getInstance();
    final backup = prefs.getKeys().singleWhere(
      (k) => k.startsWith('backup.counters.'),
    );
    expect(prefs.getString(backup), 'not json');
  });

  test('one bad entry does not take the others with it', () async {
    final store = await open({
      'counters': jsonEncode([
        {'id': '1', 'label': 'Good'},
        {'id': 2},
      ]),
    });
    expect(store.counters.single.label, 'Good');
    expect(store.unreadableData, isNotNull);
  });

  test('a counter whose group is missing is still shown', () async {
    final store = await open({
      'counters': jsonEncode([
        {'id': '1', 'label': 'Lost', 'groupId': 'gone'},
      ]),
    });
    expect(store.countersIn(null).single.label, 'Lost');
  });

  test('undo takes back one tap', () async {
    final store = await open();
    final c = store.addCounter('A');
    store.increment(c);
    final first = c.lastPressed;
    now = now.add(const Duration(minutes: 5));
    final undo = store.increment(c);
    undo();
    undo();
    expect(c.count, 1);
    expect(c.allTimeCount, 1);
    expect(c.lastPressed, first);
    expect(c.history, hasLength(1));
  });

  test('reset keeps history and can be undone', () async {
    final store = await open();
    final c = store.addCounter('A');
    store.increment(c);
    final undo = store.reset(c);
    expect(c.count, 0);
    expect(c.lastPressed, isNull);
    expect(c.allTimeCount, 1);
    expect(c.history, hasLength(1));
    undo();
    expect(c.count, 1);
    expect(c.lastPressed, now);
  });

  test('all time can be reset too, and brought back', () async {
    final store = await open();
    final c = store.addCounter('A');
    store.increment(c);
    store.increment(c);
    final undo = store.reset(c, allTime: true);
    expect(c.count, 0);
    expect(c.allTimeCount, 0);
    expect(c.history, hasLength(2));

    store.increment(c); // A tap before Undo is kept.
    undo();
    expect(c.count, 3);
    expect(c.allTimeCount, 3);
  });

  test('deleting a counter or group can be undone', () async {
    final store = await open();
    final group = store.addGroup('G');
    final a = store.addCounter('A', groupId: group.id);
    store.addCounter('B');

    final undoCounter = store.removeCounter(a);
    expect(store.counters, hasLength(1));
    undoCounter();
    expect(store.counters.first, a);

    final undoGroup = store.removeGroup(group);
    expect(a.groupId, isNull);
    undoGroup();
    expect(a.groupId, group.id);
    expect(store.groups.single, group);
  });

  test('reordering stays within the group', () async {
    final store = await open();
    final group = store.addGroup('G');
    store.addCounter('A');
    store.addCounter('X', groupId: group.id);
    store.addCounter('B');
    store.addCounter('C');

    store.reorderCounters(null, 0, 3); // A to the end.
    expect(store.countersIn(null).map((c) => c.label), ['B', 'C', 'A']);
    expect(store.countersIn(group.id).single.label, 'X');
  });

  test('widget data follows the order on screen', () async {
    final store = await open();
    final group = store.addGroup('G');
    store.addCounter('Grouped', groupId: group.id);
    store.addCounter('Loose');
    final data = jsonDecode(widgetPayload(store.counters, store.groups));
    expect([for (final c in data as List) c['label']], ['Loose', 'Grouped']);
  });

  test('time since is worded for people', () {
    String ago(Duration d) => timeSince(now.subtract(d), now: now);
    expect(timeSince(null), 'Never');
    expect(ago(const Duration(seconds: 30)), 'Just now');
    expect(ago(const Duration(minutes: -5)), 'Just now');
    expect(ago(const Duration(minutes: 5)), '5 min ago');
    expect(ago(const Duration(hours: 3)), '3 h ago');
    expect(ago(const Duration(hours: 2, minutes: 15)), '2 h 15 min ago');
    expect(ago(const Duration(days: 1)), '1 day ago');
    expect(ago(const Duration(days: 7)), '7 days ago');
    expect(ago(const Duration(days: 21)), '3 weeks ago');
    expect(ago(const Duration(days: 90)), '3 months ago');
    expect(ago(const Duration(days: 800)), '2 years ago');
  });

  test('daily counts cover whole local days', () {
    final today = DateTime(2026, 12, 27, 15);
    final days = dailyCounts(
      [
        DateTime(2026, 12, 27, 0, 1).toUtc(),
        DateTime(2026, 12, 26, 23, 59).toUtc(),
        DateTime(2026, 12, 1).toUtc(),
      ],
      today,
      days: 3,
    );
    expect(days.map((d) => d.count), [0, 1, 1]);
  });
}
