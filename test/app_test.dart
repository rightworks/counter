import 'package:counter/main.dart';
import 'package:counter/store.dart';
import 'package:counter/time_since_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<CounterStore> start(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    SharedPreferences.setMockInitialValues({});
    final store = CounterStore();
    await store.load();
    await tester.pumpWidget(CounterApp(store: store));
    return store;
  }

  testWidgets('add a counter, tap it, then undo', (tester) async {
    final store = await start(tester);
    await tester.tap(find.text('New counter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final line = find.byType(TimeSinceText);
    expect(find.textContaining('ago'), findsNothing);
    final blankHeight = tester.getSize(line).height;

    await tester.tap(find.text('Coffee'));
    await tester.pumpAndSettle();
    expect(store.counters.single.count, 1);
    expect(find.text('<1 min ago'), findsOneWidget);
    // The blank line was already taking up the same room.
    expect(tester.getSize(line).height, blankHeight);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.counters.single.count, 0);
    expect(find.textContaining('ago'), findsNothing);
  });

  testWidgets('a group with no taps shows only its total', (tester) async {
    final store = await start(tester);
    store.addGroup('Health');
    await tester.pump();
    expect(find.text('Total 0'), findsOneWidget);
  });

  testWidgets('the undo message goes away by itself', (tester) async {
    final store = await start(tester);
    store.addCounter('Coffee');
    await tester.pump();
    await tester.tap(find.text('Coffee'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('reset and delete from the tile menu', (tester) async {
    final store = await start(tester);
    store.increment(store.addCounter('Coffee'));
    await tester.pump();

    await tester.tap(find.byTooltip('Options for Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset count'));
    await tester.pumpAndSettle();
    expect(store.counters.single.count, 0);

    await tester.tap(find.byTooltip('Options for Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(store.counters, isEmpty);
  });

  testWidgets('reset buttons on the tile', (tester) async {
    final store = await start(tester);
    final coffee = store.addCounter('Coffee');
    store.increment(coffee);
    await tester.pump();

    await tester.tap(find.byTooltip('Reset Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset count'));
    await tester.pumpAndSettle();
    expect((coffee.count, coffee.allTimeCount), (0, 1));

    await tester.tap(find.byTooltip('Reset Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset count and all time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(coffee.allTimeCount, 1);

    await tester.tap(find.byTooltip('Reset Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset count and all time'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect((coffee.count, coffee.allTimeCount), (0, 0));
  });

  testWidgets('history, edit and reorder screens open', (tester) async {
    final store = await start(tester);
    final group = store.addGroup('Health');
    final water = store.addCounter('Water', groupId: group.id);
    store.increment(water);
    await tester.pump();

    await tester.tap(find.byTooltip('Options for Water'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Last 14 days'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options for Water'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tea');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(water.label, 'Tea');
    expect(water.groupId, group.id);

    await tester.tap(find.byTooltip('Reorder'));
    await tester.pumpAndSettle();
    expect(find.text('Tea'), findsOneWidget);
  });

  for (final (name, size, scale) in [
    ('small phone, large text', const Size(320, 568), 2.0),
    ('small phone, largest text', const Size(375, 667), 3.1),
    ('tablet', const Size(1032, 1376), 1.0),
    ('landscape phone', const Size(852, 393), 1.0),
  ]) {
    testWidgets('nothing overflows: $name', (tester) async {
      final store = await start(tester, size: size, textScale: scale);
      final group = store.addGroup('A group with a rather long name indeed');
      for (var i = 0; i < 5; i++) {
        final c = store.addCounter(
          'A counter with a long name $i',
          groupId: i.isEven ? group.id : null,
        );
        store.increment(c);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
