import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';

void main() {
  runApp(const CounterApp());
}

class CounterApp extends StatelessWidget {
  const CounterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Counters',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueGrey,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const CounterPage(),
    );
  }
}

class Counter {
  final String id;
  String label;
  int count;
  int allTimeCount;
  DateTime? lastPressed;

  Counter({
    required this.id,
    required this.label,
    this.count = 0,
    this.allTimeCount = 0,
    this.lastPressed,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'count': count,
    'allTimeCount': allTimeCount,
    'lastPressed': lastPressed?.toIso8601String(),
  };

  static Counter fromJson(Map<String, dynamic> json) => Counter(
    id: json['id'],
    label: json['label'],
    count: json['count'] ?? 0,
    allTimeCount: json['allTimeCount'] ?? 0,
    lastPressed: json['lastPressed'] != null
        ? DateTime.tryParse(json['lastPressed'])
        : null,
  );

  String get lastPressedText {
    if (lastPressed == null) return 'Never';
    final diff = DateTime.now().difference(lastPressed!);
    final hours = diff.inHours.toString().padLeft(2, '0');
    final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours:$minutes (HH:mm) ago';
  }
}

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  static const String _prefsKey = 'counters';

  List<Counter> _counters = [];
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      final List decoded = jsonDecode(raw);
      setState(
        () => _counters = decoded.map((e) => Counter.fromJson(e)).toList(),
      );
    }
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_counters.map((c) => c.toJson()).toList()),
    );
  }

  void _increment(Counter counter) {
    setState(() {
      counter.count++;
      counter.allTimeCount++;
      counter.lastPressed = DateTime.now();
    });
    _savePrefs();
  }

  void _reset(Counter counter) {
    setState(() {
      counter.count = 0;
      counter.lastPressed = null;
    });
    _savePrefs();
  }

  void _addCounter(String label) {
    setState(() {
      _counters.add(
        Counter(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          label: label,
        ),
      );
    });
    _savePrefs();
  }

  void _removeCounter(Counter counter) {
    setState(() => _counters.remove(counter));
    _savePrefs();
  }

  void _showAddDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Counter'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Label'),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              _addCounter(value.trim());
              Navigator.of(ctx).pop();
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _addCounter(controller.text.trim());
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _counterCard(Counter counter) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey(counter.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete, color: colorScheme.onError),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Remove Counter'),
                content: Text('Remove "${counter.label}"?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => _removeCounter(counter),
      child: Card(
        shadowColor: Colors.white70,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(counter.label, style: textTheme.titleMedium),
                    Text('${counter.count}', style: textTheme.displaySmall),
                    Text(
                      'Last: ${counter.lastPressedText}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'All time: ${counter.allTimeCount}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  FilledButton(
                    onPressed: () => _increment(counter),
                    child: const Text('Increase'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _reset(counter),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Counters'), centerTitle: true),
      body: _counters.isEmpty
          ? Center(
              child: Text(
                'No counters yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _counters.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) => _counterCard(_counters[index]),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
