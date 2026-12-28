/// The colors a counter tile can have, in light and dark.
library;

import 'package:flutter/material.dart';

const List<({String name, Color seed})> tileColors = [
  (name: 'Violet', seed: Color(0xFF6750A4)),
  (name: 'Orange', seed: Color(0xFFE8710A)),
  (name: 'Blue', seed: Color(0xFF1A73E8)),
  (name: 'Green', seed: Color(0xFF1E8E3E)),
  (name: 'Pink', seed: Color(0xFFD01884)),
  (name: 'Teal', seed: Color(0xFF00897B)),
  (name: 'Yellow', seed: Color(0xFFF9AB00)),
  (name: 'Red', seed: Color(0xFFD93025)),
];

final Map<(int, Brightness), ({Color background, Color foreground})> _cache =
    {};

({Color background, Color foreground}) tileStyle(
  int index,
  Brightness brightness,
) {
  final i = index % tileColors.length;
  return _cache.putIfAbsent((i, brightness), () {
    final scheme = ColorScheme.fromSeed(
      seedColor: tileColors[i].seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    return brightness == Brightness.light
        ? (
            background: scheme.primaryFixed,
            foreground: scheme.onPrimaryFixed,
          )
        : (
            background: scheme.onPrimaryFixedVariant,
            foreground: scheme.primaryFixed,
          );
  });
}
