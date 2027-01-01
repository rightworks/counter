# Counters

Tap a tile to count, and see how long it has been since the last tap. A Flutter
app for iPhone and iPad with groups, history, undo and Home Screen widgets.

## Run and test

```bash
flutter run
```

```bash
flutter test
```

## Layout

| Path | What it holds |
| --- | --- |
| `lib/models.dart` | Counters and groups, and how they are saved |
| `lib/store.dart` | Changes, undo, loading and saving |
| `lib/home_page.dart`, `lib/counter_tile.dart` | The main screen |
| `lib/history_page.dart`, `lib/reorder_page.dart` | Other screens |
| `ios/CounterWidget/` | The Home Screen widgets (SwiftUI, iOS 17+) |
| `store/` | App Store listing, privacy policy and screenshots |

The app passes its counters to the widget through the app group
`group.thexad.counter`. The widget's "time since" wording in
`CounterWidget.swift` mirrors `lib/time_format.dart`: change both together.

The privacy text appears in both `lib/about_page.dart` and
`store/site/privacy/index.html`.
