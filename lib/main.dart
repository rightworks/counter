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

// ─── Models ───────────────────────────────────────────────────────────────────

class CounterGroup {
  final String id;
  String label;

  CounterGroup({required this.id, required this.label});

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  static CounterGroup fromJson(Map<String, dynamic> json) =>
      CounterGroup(id: json['id'], label: json['label']);
}

class Counter {
  final String id;
  String label;
  String? groupId;
  int count;
  int allTimeCount;
  DateTime? lastPressed;

  Counter({
    required this.id,
    required this.label,
    this.groupId,
    this.count = 0,
    this.allTimeCount = 0,
    this.lastPressed,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'groupId': groupId,
    'count': count,
    'allTimeCount': allTimeCount,
    'lastPressed': lastPressed?.toIso8601String(),
  };

  static Counter fromJson(Map<String, dynamic> json) => Counter(
    id: json['id'],
    label: json['label'],
    groupId: json['groupId'],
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

// ─── Page ─────────────────────────────────────────────────────────────────────

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  static const String _countersKey = 'counters';
  static const String _groupsKey = 'groups';

  List<Counter> _counters = [];
  List<CounterGroup> _groups = [];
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

  // ─── Persistence ────────────────────────────────────────────────────────────

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawCounters = prefs.getString(_countersKey);
    final rawGroups = prefs.getString(_groupsKey);
    setState(() {
      if (rawGroups != null) {
        final List decoded = jsonDecode(rawGroups);
        _groups = decoded.map((e) => CounterGroup.fromJson(e)).toList();
      }
      if (rawCounters != null) {
        final List decoded = jsonDecode(rawCounters);
        _counters = decoded.map((e) => Counter.fromJson(e)).toList();
      }
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _countersKey,
      jsonEncode(_counters.map((c) => c.toJson()).toList()),
    );
    await prefs.setString(
      _groupsKey,
      jsonEncode(_groups.map((g) => g.toJson()).toList()),
    );
  }

  // ─── Counter actions ────────────────────────────────────────────────────────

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

  void _removeCounter(Counter counter) {
    setState(() => _counters.remove(counter));
    _savePrefs();
  }

  void _addCounter(String label, String? groupId) {
    setState(() {
      _counters.add(Counter(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
        groupId: groupId,
      ));
    });
    _savePrefs();
  }

  void _reassignCounter(Counter counter, String? groupId) {
    setState(() => counter.groupId = groupId);
    _savePrefs();
  }

  // ─── Group actions ───────────────────────────────────────────────────────────

  void _addGroup(String label) {
    setState(() {
      _groups.add(CounterGroup(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
      ));
    });
    _savePrefs();
  }

  void _removeGroup(CounterGroup group) {
    setState(() {
      // Ungroup counters belonging to this group
      for (final c in _counters) {
        if (c.groupId == group.id) c.groupId = null;
      }
      _groups.remove(group);
    });
    _savePrefs();
  }

  // ─── Dialogs ────────────────────────────────────────────────────────────────

  void _showAddCounterDialog({String? preselectedGroupId}) {
    final labelController = TextEditingController();
    String? selectedGroupId = preselectedGroupId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Counter'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Label'),
                onSubmitted: (_) => _submitAddCounter(
                    ctx, labelController.text, selectedGroupId),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: selectedGroupId,
                decoration: const InputDecoration(labelText: 'Group'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Ungrouped')),
                  ..._groups.map((g) => DropdownMenuItem(
                    value: g.id,
                    child: Text(g.label),
                  )),
                ],
                onChanged: (val) => setDialogState(() => selectedGroupId = val),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => _submitAddCounter(
                  ctx, labelController.text, selectedGroupId),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _submitAddCounter(BuildContext ctx, String label, String? groupId) {
    if (label.trim().isNotEmpty) {
      _addCounter(label.trim(), groupId);
      Navigator.of(ctx).pop();
    }
  }

  void _showAddGroupDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Group'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Group name'),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              _addGroup(value.trim());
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
                _addGroup(controller.text.trim());
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showReassignDialog(Counter counter) {
    String? selectedGroupId = counter.groupId;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Move "${counter.label}"'),
          content: DropdownButtonFormField<String?>(
            initialValue: selectedGroupId,
            decoration: const InputDecoration(labelText: 'Group'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Ungrouped')),
              ..._groups.map((g) => DropdownMenuItem(
                value: g.id,
                child: Text(g.label),
              )),
            ],
            onChanged: (val) => setDialogState(() => selectedGroupId = val),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                _reassignCounter(counter, selectedGroupId);
                Navigator.of(ctx).pop();
              },
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteGroupDialog(CounterGroup group) {
    final affectedCount = _counters.where((c) => c.groupId == group.id).length;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Group'),
        content: Text(
          affectedCount > 0
              ? 'Remove "${group.label}"? Its $affectedCount counter${affectedCount == 1 ? '' : 's'} will become ungrouped.'
              : 'Remove "${group.label}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              _removeGroup(group);
              Navigator.of(ctx).pop();
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  // ─── Widgets ─────────────────────────────────────────────────────────────────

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
        ) ?? false;
      },
      onDismissed: (_) => _removeCounter(counter),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onLongPress: () => _showReassignDialog(counter),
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
      ),
    );
  }

  Widget _groupCard(CounterGroup group) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final groupCounters = _counters.where((c) => c.groupId == group.id).toList();
    final totalCount = groupCounters.fold(0, (sum, c) => sum + c.count);
    final lastPressed = groupCounters
        .where((c) => c.lastPressed != null)
        .map((c) => c.lastPressed!)
        .fold<DateTime?>(null, (latest, dt) =>
    latest == null || dt.isAfter(latest) ? dt : latest);

    String groupLastPressedText() {
      if (lastPressed == null) return 'Never';
      final diff = DateTime.now().difference(lastPressed);
      final hours = diff.inHours.toString().padLeft(2, '0');
      final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
      return '$hours:$minutes (HH:mm) ago';
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group header
          Container(
            color: colorScheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group.label, style: textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        'Total: $totalCount  •  Last: ${groupLastPressedText()}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: colorScheme.error),
                  onPressed: () => _showDeleteGroupDialog(group),
                ),
              ],
            ),
          ),
          // Nested counters
          if (groupCounters.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No counters in this group.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Column(
                children: groupCounters
                    .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _counterCard(c),
                ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  void _showFabMenu() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add Counter'),
              onTap: () {
                Navigator.of(ctx).pop();
                _showAddCounterDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Add Group'),
              onTap: () {
                Navigator.of(ctx).pop();
                _showAddGroupDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ungrouped = _counters.where((c) => c.groupId == null).toList();
    final isEmpty = _counters.isEmpty && _groups.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Counters'), centerTitle: true),
      body: isEmpty
          ? Center(
        child: Text(
          'No counters yet.\nTap + to add one.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Ungrouped counters
          ...ungrouped.map((c) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _counterCard(c),
          )),
          // Groups
          ..._groups.map((g) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _groupCard(g),
          )),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showFabMenu,
        child: const Icon(Icons.add),
      ),
    );
  }
}