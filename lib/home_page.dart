import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'about_page.dart';
import 'counter_tile.dart';
import 'dialogs.dart';
import 'history_page.dart';
import 'models.dart';
import 'reorder_page.dart';
import 'store.dart';
import 'time_since_text.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.store});

  final CounterStore store;

  // ─── Actions ─────────────────────────────────────────────────────────────

  void _offerUndo(BuildContext context, String message, Undo undo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          // Without this a snack bar with an action never goes away.
          persist: false,
          action: SnackBarAction(label: 'Undo', onPressed: undo),
        ),
      );
  }

  void _increment(BuildContext context, Counter counter) {
    HapticFeedback.lightImpact();
    final undo = store.increment(counter);
    _offerUndo(context, 'Added 1 to ${counter.label}', undo);
  }

  static const _resetItems = [
    (value: 'reset', icon: Icons.restart_alt, label: 'Reset count'),
    (
      value: 'resetAll',
      icon: Icons.delete_sweep_outlined,
      label: 'Reset count and all time',
    ),
  ];

  Future<void> _showResetMenu(BuildContext context, Counter counter) async {
    HapticFeedback.selectionClick();
    final action = await _menu(context, counter.label, _resetItems);
    if (!context.mounted || action == null) return;
    await _reset(context, counter, allTime: action == 'resetAll');
  }

  Future<void> _reset(
    BuildContext context,
    Counter counter, {
    required bool allTime,
  }) async {
    // The all-time total takes much longer to build up, so ask first.
    if (allTime) {
      final yes = await confirm(
        context,
        title: 'Reset all time?',
        message:
            'The count and the all-time total of "${counter.label}" will be '
            'set to zero. Its history is kept.',
        action: 'Reset',
      );
      if (!yes || !context.mounted) return;
    }
    HapticFeedback.mediumImpact();
    final undo = store.reset(counter, allTime: allTime);
    _offerUndo(context, 'Reset ${counter.label}', undo);
  }

  Future<void> _showCounterMenu(BuildContext context, Counter counter) async {
    HapticFeedback.selectionClick();
    final action = await _menu(context, counter.label, [
      (value: 'history', icon: Icons.history, label: 'History'),
      (value: 'edit', icon: Icons.edit_outlined, label: 'Edit'),
      ..._resetItems,
      (value: 'delete', icon: Icons.delete_outline, label: 'Delete'),
    ]);
    if (!context.mounted) return;
    switch (action) {
      case 'history':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                HistoryPage(store: store, counterId: counter.id),
          ),
        );
      case 'edit':
        await showCounterDialog(context, store, counter: counter);
      case 'reset':
      case 'resetAll':
        await _reset(context, counter, allTime: action == 'resetAll');
      case 'delete':
        final yes = await confirm(
          context,
          title: 'Delete counter?',
          message: '"${counter.label}" and its history will be deleted.',
          action: 'Delete',
        );
        if (!yes || !context.mounted) return;
        HapticFeedback.mediumImpact();
        final undo = store.removeCounter(counter);
        _offerUndo(context, 'Deleted ${counter.label}', undo);
    }
  }

  Future<void> _showGroupMenu(BuildContext context, CounterGroup group) async {
    final action = await _menu(context, group.label, [
      (value: 'add', icon: Icons.add, label: 'Add counter here'),
      (value: 'rename', icon: Icons.edit_outlined, label: 'Rename'),
      (value: 'delete', icon: Icons.delete_outline, label: 'Delete group'),
    ]);
    if (!context.mounted) return;
    switch (action) {
      case 'add':
        await showCounterDialog(context, store, groupId: group.id);
      case 'rename':
        await showGroupDialog(context, store, group: group);
      case 'delete':
        final n = store.countersIn(group.id).length;
        final yes = await confirm(
          context,
          title: 'Delete group?',
          message: n == 0
              ? '"${group.label}" will be deleted.'
              : '"${group.label}" will be deleted. Its $n '
                    'counter${n == 1 ? '' : 's'} will be kept.',
          action: 'Delete',
        );
        if (!yes || !context.mounted) return;
        final undo = store.removeGroup(group);
        _offerUndo(context, 'Deleted group ${group.label}', undo);
    }
  }

  Future<void> _showAddMenu(BuildContext context) async {
    final action = await _menu(context, null, [
      (value: 'counter', icon: Icons.add, label: 'New counter'),
      (value: 'group', icon: Icons.folder_outlined, label: 'New group'),
    ]);
    if (!context.mounted) return;
    if (action == 'counter') await showCounterDialog(context, store);
    if (action == 'group' && context.mounted) {
      await showGroupDialog(context, store);
    }
  }

  Future<String?> _menu(
    BuildContext context,
    String? title,
    List<({String value, IconData icon, String label})> items,
  ) => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            for (final item in items)
              ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                onTap: () => Navigator.of(context).pop(item.value),
              ),
          ],
        ),
      ),
    ),
  );

  // ─── Layout ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            top: false,
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverAppBar.medium(
                  title: const Text('Counters'),
                  actions: [
                    if (store.loaded && !store.isEmpty)
                      IconButton(
                        tooltip: 'Reorder',
                        icon: const Icon(Icons.swap_vert),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReorderPage(store: store),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'About and privacy',
                      icon: const Icon(Icons.info_outline),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutPage(),
                        ),
                      ),
                    ),
                  ],
                ),
                ..._content(context),
              ],
            ),
          ),
          floatingActionButton: store.loaded
              ? FloatingActionButton(
                  tooltip: 'Add',
                  onPressed: () => _showAddMenu(context),
                  child: const Icon(Icons.add),
                )
              : null,
        );
      },
    );
  }

  List<Widget> _content(BuildContext context) {
    if (store.loadFailed) {
      return [
        _Message(
          icon: Icons.error_outline,
          title: 'Could not open your counters',
          text: 'Nothing has been changed. Please try again.',
          action: FilledButton(
            onPressed: store.load,
            child: const Text('Try again'),
          ),
        ),
      ];
    }
    if (!store.loaded) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
      ];
    }
    final ungrouped = store.countersIn(null);
    return [
      if (store.saveFailed)
        const _Banner(
          text: 'Your latest change could not be saved on this device.',
        ),
      if (store.unreadableData != null)
        _Banner(
          text:
              'Some saved data could not be read. A backup of it was kept '
              'on this device.',
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(
                ClipboardData(text: store.unreadableData ?? ''),
              ),
              child: const Text('Copy data'),
            ),
            TextButton(
              onPressed: store.dismissUnreadableData,
              child: const Text('OK'),
            ),
          ],
        ),
      if (store.isEmpty)
        _Message(
          icon: Icons.touch_app_outlined,
          title: 'Start counting',
          text: 'Add a counter, then tap its tile to add one.',
          action: FilledButton.icon(
            onPressed: () => showCounterDialog(context, store),
            icon: const Icon(Icons.add),
            label: const Text('New counter'),
          ),
        ),
      if (ungrouped.isNotEmpty) _grid(context, ungrouped),
      for (final group in store.groups) ..._group(context, group),
      // Room to scroll the last tiles clear of the add button.
      SliverToBoxAdapter(
        child: SizedBox(height: 96 + MediaQuery.paddingOf(context).bottom),
      ),
    ];
  }

  Widget _grid(BuildContext context, List<Counter> counters) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    sliver: SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230,
        mainAxisExtent: CounterTile.heightFor(context),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: counters.length,
      itemBuilder: (context, index) {
        final counter = counters[index];
        return CounterTile(
          key: ValueKey(counter.id),
          counter: counter,
          onTap: () => _increment(context, counter),
          onReset: () => _showResetMenu(context, counter),
          onMore: () => _showCounterMenu(context, counter),
        );
      },
    ),
  );

  List<Widget> _group(BuildContext context, CounterGroup group) {
    final theme = Theme.of(context);
    final members = store.countersIn(group.id);
    final total = members.fold(0, (sum, c) => sum + c.count);
    DateTime? last;
    for (final c in members) {
      final time = c.lastPressed;
      if (time != null && (last == null || time.isAfter(last))) last = time;
    }
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 2),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    TimeSinceText(
                      last,
                      prefix: 'Total $total  •  Last: ',
                      fallback: 'Total $total',
                      style: muted,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Options for group ${group.label}',
                icon: const Icon(Icons.more_horiz),
                onPressed: () => _showGroupMenu(context, group),
              ),
            ],
          ),
        ),
      ),
      if (members.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    showCounterDialog(context, store, groupId: group.id),
                icon: const Icon(Icons.add),
                label: const Text('Add a counter'),
              ),
            ),
          ),
        )
      else
        _grid(context, members),
    ];
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            action,
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, this.actions = const []});

  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SliverToBoxAdapter(
      child: Card(
        color: scheme.errorContainer,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text, style: TextStyle(color: scheme.onErrorContainer)),
              OverflowBar(alignment: MainAxisAlignment.end, children: actions),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
