/// Data types for counters and groups, and their saved (JSON) form.
library;

class CounterGroup {
  final String id;
  String label;

  CounterGroup({required this.id, required this.label});

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  static CounterGroup fromJson(Map<String, dynamic> json) => CounterGroup(
    id: json['id'] as String,
    label: json['label'] as String,
  );
}

class Counter {
  /// Oldest entries are dropped beyond this, so saving stays quick.
  static const int maxHistory = 5000;

  final String id;
  String label;
  String? groupId;
  int colorIndex;
  int count;
  int allTimeCount;

  /// Always UTC, so that changing time zone does not shift "time since".
  DateTime? lastPressed;

  /// Every recorded press, oldest first, in UTC.
  final List<DateTime> history;

  Counter({
    required this.id,
    required this.label,
    this.groupId,
    this.colorIndex = 0,
    this.count = 0,
    this.allTimeCount = 0,
    DateTime? lastPressed,
    List<DateTime>? history,
  }) : lastPressed = lastPressed?.toUtc(),
       history = history ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'groupId': groupId,
    'colorIndex': colorIndex,
    'count': count,
    'allTimeCount': allTimeCount,
    'lastPressed': lastPressed?.toIso8601String(),
    'history': [for (final t in history) t.millisecondsSinceEpoch],
  };

  /// [fallbackColor] is used for counters saved before colors existed.
  static Counter fromJson(
    Map<String, dynamic> json, {
    int fallbackColor = 0,
  }) {
    final last = json['lastPressed'] as String?;
    final history = (json['history'] as List?) ?? const [];
    return Counter(
      id: json['id'] as String,
      label: json['label'] as String,
      groupId: json['groupId'] as String?,
      colorIndex: (json['colorIndex'] as int?) ?? fallbackColor,
      count: (json['count'] as int?) ?? 0,
      allTimeCount: (json['allTimeCount'] as int?) ?? 0,
      // Times saved by the first version have no zone and are read as local.
      lastPressed: last == null ? null : DateTime.tryParse(last),
      history: [
        for (final ms in history)
          DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true),
      ],
    );
  }
}
