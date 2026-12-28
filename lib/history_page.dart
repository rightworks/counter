import 'dart:math';

import 'package:flutter/material.dart';

import 'models.dart';
import 'palette.dart';
import 'store.dart';
import 'time_since_text.dart';

/// Presses per local calendar day for the [days] days ending at [now].
List<({DateTime day, int count})> dailyCounts(
  List<DateTime> history,
  DateTime now, {
  int days = 14,
}) {
  final counts = <DateTime, int>{};
  for (final time in history) {
    final local = time.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    counts[day] = (counts[day] ?? 0) + 1;
  }
  return [
    for (var i = days - 1; i >= 0; i--)
      // Built from calendar parts, so daylight saving cannot skip a day.
      (
        day: DateTime(now.year, now.month, now.day - i),
        count: counts[DateTime(now.year, now.month, now.day - i)] ?? 0,
      ),
  ];
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.store, required this.counterId});

  final CounterStore store;
  final String counterId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final counter = store.counter(counterId);
        return Scaffold(
          appBar: AppBar(title: Text(counter?.label ?? 'History')),
          body: counter == null ? const SizedBox() : _body(context, counter),
        );
      },
    );
  }

  Widget _body(BuildContext context, Counter counter) {
    final theme = Theme.of(context);
    final labels = MaterialLocalizations.of(context);
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    // Newest first, with a heading wherever the day changes.
    final rows = <Object>[];
    DateTime? day;
    for (final time in counter.history.reversed) {
      final local = time.toLocal();
      final thisDay = DateTime(local.year, local.month, local.day);
      if (thisDay != day) {
        day = thisDay;
        rows.add(labels.formatFullDate(thisDay));
      }
      rows.add(local);
    }

    return ListView.builder(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _Stat(label: 'Now', value: '${counter.count}'),
                    _Stat(label: 'All time', value: '${counter.allTimeCount}'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TimeSinceText(
                  counter.lastPressed,
                  prefix: 'Last: ',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text('Last 14 days', style: theme.textTheme.titleMedium),
              ),
              _Chart(
                data: dailyCounts(counter.history, DateTime.now()),
                color: theme.brightness == Brightness.light
                    ? tileColors[counter.colorIndex % tileColors.length].seed
                    : tileStyle(
                        counter.colorIndex,
                        theme.brightness,
                      ).foreground,
              ),
              const Divider(height: 32),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No taps recorded yet. New taps will show up here.',
                    textAlign: TextAlign.center,
                    style: muted,
                  ),
                ),
            ],
          );
        }
        final row = rows[index - 1];
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(row, style: theme.textTheme.titleSmall),
          );
        }
        return ListTile(
          dense: true,
          title: Text(
            labels.formatTimeOfDay(
              TimeOfDay.fromDateTime(row as DateTime),
              alwaysUse24HourFormat: use24,
            ),
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelLarge),
            Text(value, style: theme.textTheme.displaySmall),
          ],
        ),
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.data, required this.color});

  final List<({DateTime day, int count})> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final style = Theme.of(context).textTheme.labelSmall;
    final top = data.fold(1, (m, d) => max(m, d.count));
    return SizedBox(
      height: 140,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final d in data)
              Expanded(
                child: Semantics(
                  label: '${labels.formatMediumDate(d.day)}: ${d.count}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          d.count == 0 ? '' : '${d.count}',
                          style: style,
                        ),
                      ),
                      Container(
                        height: d.count == 0 ? 2 : 4 + 84 * d.count / top,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: d.count == 0
                              ? color.withValues(alpha: 0.25)
                              : color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${d.day.day}', style: style),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
