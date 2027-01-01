import 'package:flutter/material.dart';

/// Keep in step with store/site/privacy/index.html.
const String privacyText =
    'Counters does not collect, send or share any information.\n\n'
    'Your counters, groups and history are stored only on your device, and '
    'are shared with the Home Screen widget on that device. They may be '
    'included in your device backups, which are handled by Apple under your '
    'settings.\n\n'
    'There are no accounts, no advertising and no analytics. Deleting the app '
    'deletes its data.';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text('How it works', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Tap a tile to add one. Use the round arrow to reset its count, '
            'or its all-time total too. Hold it, or tap its menu, to see its '
            'history, edit or delete it.\n\n'
            'To add the widget, hold your Home Screen, choose Edit, then Add '
            'Widget, and search for Counter.',
          ),
          const SizedBox(height: 24),
          Text('Privacy', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(privacyText),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () => showLicensePage(context: context),
              child: const Text('Open-source licenses'),
            ),
          ),
        ],
      ),
    );
  }
}
