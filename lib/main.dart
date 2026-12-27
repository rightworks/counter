import 'package:flutter/material.dart';

import 'home_page.dart';
import 'store.dart';
import 'widget_bridge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CounterStore(publish: publishToWidget);
  store.load();
  runApp(CounterApp(store: store));
}

class CounterApp extends StatelessWidget {
  const CounterApp({super.key, required this.store});

  final CounterStore store;

  static ThemeData _theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blueGrey,
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Counters',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: HomePage(store: store),
    );
  }
}
