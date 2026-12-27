import 'package:flutter/material.dart';

import 'palette.dart';
import 'store.dart';

/// Drag to change the order of groups, and of counters within each group.
class ReorderPage extends StatelessWidget {
  const ReorderPage({super.key, required this.store});

  final CounterStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reorder')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final brightness = Theme.of(context).brightness;
          final headings = Theme.of(context).textTheme.titleMedium;
          Widget heading(String text) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Text(text, style: headings),
          );

          Widget section(String? groupId) {
            final counters = store.countersIn(groupId);
            return ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorder: (from, to) =>
                  store.reorderCounters(groupId, from, to),
              children: [
                for (var i = 0; i < counters.length; i++)
                  ReorderableDelayedDragStartListener(
                    key: ValueKey(counters[i].id),
                    index: i,
                    child: ListTile(
                      leading: Icon(
                        Icons.circle,
                        color: tileStyle(
                          counters[i].colorIndex,
                          brightness,
                        ).background,
                      ),
                      title: Text(counters[i].label),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }

          final groups = store.groups;
          return ListView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              if (groups.length > 1) ...[
                heading('Groups'),
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorder: store.reorderGroups,
                  children: [
                    for (var i = 0; i < groups.length; i++)
                      ReorderableDelayedDragStartListener(
                        key: ValueKey(groups[i].id),
                        index: i,
                        child: ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(groups[i].label),
                          trailing: ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (store.countersIn(null).isNotEmpty) ...[
                heading(groups.isEmpty ? 'Counters' : 'No group'),
                section(null),
              ],
              for (final group in groups)
                if (store.countersIn(group.id).isNotEmpty) ...[
                  heading(group.label),
                  section(group.id),
                ],
            ],
          );
        },
      ),
    );
  }
}
