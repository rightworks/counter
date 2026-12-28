import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'palette.dart';
import 'store.dart';

const int maxLabelLength = 40;

/// Adds a counter, or edits [counter] if one is given.
Future<void> showCounterDialog(
  BuildContext context,
  CounterStore store, {
  Counter? counter,
  String? groupId,
}) => showDialog(
  context: context,
  builder: (_) =>
      _CounterDialog(store: store, counter: counter, groupId: groupId),
);

/// Adds a group, or renames [group] if one is given.
Future<void> showGroupDialog(
  BuildContext context,
  CounterStore store, {
  CounterGroup? group,
}) => showDialog(
  context: context,
  builder: (_) => _GroupDialog(store: store, group: group),
);

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

class _CounterDialog extends StatefulWidget {
  const _CounterDialog({required this.store, this.counter, this.groupId});

  final CounterStore store;
  final Counter? counter;
  final String? groupId;

  @override
  State<_CounterDialog> createState() => _CounterDialogState();
}

class _CounterDialogState extends State<_CounterDialog> {
  late final TextEditingController _label = TextEditingController(
    text: widget.counter?.label,
  );
  late String? _groupId = widget.counter?.groupId ?? widget.groupId;
  late int _color =
      widget.counter?.colorIndex ??
      widget.store.counters.length % tileColors.length;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _submit() {
    final label = _label.text.trim();
    if (label.isEmpty) return;
    final counter = widget.counter;
    if (counter == null) {
      widget.store.addCounter(label, groupId: _groupId, colorIndex: _color);
    } else {
      widget.store.updateCounter(
        counter,
        label: label,
        groupId: _groupId,
        colorIndex: _color,
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final adding = widget.counter == null;
    return AlertDialog(
      scrollable: true,
      title: Text(adding ? 'New counter' : 'Edit counter'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _label,
            autofocus: adding,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxLabelLength),
            ],
            decoration: const InputDecoration(labelText: 'Name'),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.store.groups.isNotEmpty) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _groupId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Group'),
              items: [
                const DropdownMenuItem(value: null, child: Text('No group')),
                for (final g in widget.store.groups)
                  DropdownMenuItem(
                    value: g.id,
                    child: Text(g.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => _groupId = value,
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            children: [
              for (var i = 0; i < tileColors.length; i++)
                IconButton(
                  tooltip: tileColors[i].name,
                  isSelected: i == _color,
                  onPressed: () => setState(() => _color = i),
                  icon: Icon(
                    i == _color ? Icons.check_circle : Icons.circle,
                    size: 32,
                    color: brightness == Brightness.light
                        ? tileColors[i].seed
                        : tileStyle(i, brightness).foreground,
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(adding ? 'Add' : 'Save')),
      ],
    );
  }
}

class _GroupDialog extends StatefulWidget {
  const _GroupDialog({required this.store, this.group});

  final CounterStore store;
  final CounterGroup? group;

  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late final TextEditingController _label = TextEditingController(
    text: widget.group?.label,
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _submit() {
    final label = _label.text.trim();
    if (label.isEmpty) return;
    final group = widget.group;
    if (group == null) {
      widget.store.addGroup(label);
    } else {
      widget.store.renameGroup(group, label);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final adding = widget.group == null;
    return AlertDialog(
      scrollable: true,
      title: Text(adding ? 'New group' : 'Rename group'),
      content: TextField(
        controller: _label,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(maxLabelLength)],
        decoration: const InputDecoration(labelText: 'Group name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(adding ? 'Add' : 'Save')),
      ],
    );
  }
}
