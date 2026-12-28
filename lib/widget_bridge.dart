/// Hands the current counters to the iOS Home Screen widget.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'palette.dart';

const MethodChannel _channel = MethodChannel('thexad.counter/widget');

/// The data the widget reads, in the order shown in the app.
String widgetPayload(List<Counter> counters, List<CounterGroup> groups) {
  final ordered = [
    for (final groupId in [null, ...groups.map((g) => g.id)])
      ...counters.where((c) => c.groupId == groupId),
  ];
  return jsonEncode([
    for (final c in ordered)
      {
        'id': c.id,
        'label': c.label,
        'count': c.count,
        'lastPressed': c.lastPressed?.millisecondsSinceEpoch,
        'light': _colors(c.colorIndex, Brightness.light),
        'dark': _colors(c.colorIndex, Brightness.dark),
      },
  ]);
}

Map<String, int> _colors(int index, Brightness brightness) {
  final style = tileStyle(index, brightness);
  return {
    'background': style.background.toARGB32(),
    'foreground': style.foreground.toARGB32(),
  };
}

Future<void> publishToWidget(
  List<Counter> counters,
  List<CounterGroup> groups,
) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
  try {
    await _channel.invokeMethod('update', widgetPayload(counters, groups));
  } on MissingPluginException {
    // Running without the native side, as in tests.
  }
}
