// The app, driving itself through its features for the App Store preview video.
// This is not part of the app. Run it with store/video/make.py.

import 'dart:async';

import 'package:counter/counter_tile.dart';
import 'package:counter/main.dart';
import 'package:counter/store.dart';
import 'package:counter/widget_bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

final _caption = ValueNotifier<({String text, bool top})?>(null);
final _finger = ValueNotifier<Offset?>(null);

/// A full magenta screen marks where the video starts and ends.
final _slate = ValueNotifier<bool>(true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CounterStore(publish: publishToWidget);
  await store.load();
  runApp(_Overlay(child: CounterApp(store: store)));
  unawaited(_tour());
}

// ─── The tour ────────────────────────────────────────────────────────────────

Future<void> _tour() async {
  await _wait(2500);
  _say('Tap a tile to count');
  _slate.value = false;
  await _wait(600);
  await _tapTile('Coffee');
  await _wait(600);
  await _tapTile('Coffee');
  await _wait(800);

  _say('Tapped by mistake? Undo');
  await _wait(400);
  await _tapText('Undo');
  await _wait(900);

  _say('See how long it has been');
  await _wait(300);
  await _drag(const Offset(200, 700), const Offset(200, 330), 800);
  await _wait(700);
  await _drag(const Offset(200, 330), const Offset(200, 760), 600);
  await _wait(300);

  await _history('Coffee', 'History for every counter', scroll: true);
  await _history('Water', 'Spot your patterns');

  _say('Start again with a reset');
  await _wait(300);
  await _tap(_centerOf(_tooltip('Reset Coffee')));
  await _wait(700);
  await _tapText('Reset count');
  await _wait(1000);

  _say('Add your own');
  await _tap(_centerOf((w) => w is FloatingActionButton));
  await _wait(400);
  await _tapText('New counter');
  await _wait(400);
  await _type('Books read');
  await _wait(300);
  await _tapText('Add');
  await _wait(1000);

  _say('Light or dark. Widgets too.');
  await _wait(400);
  // What "flutter run" does when you press b.
  debugBrightnessOverride = Brightness.dark;
  await WidgetsBinding.instance.reassembleApplication();
  await _wait(2000);

  _slate.value = true;
}

Future<void> _history(
  String counter,
  String caption, {
  bool scroll = false,
}) async {
  _say(caption);
  await _wait(200);
  await _tap(_centerOf(_tooltip('Options for $counter')));
  await _wait(500);
  await _tapText('History');
  // The bottom, so that the counter's name stays visible.
  _say(caption, top: false);
  await _wait(1100);
  if (scroll) {
    await _drag(const Offset(200, 640), const Offset(200, 420), 600);
    await _wait(500);
  } else {
    await _wait(400);
  }
  _say(caption);
  await _tap(_centerOf((w) => w is BackButton));
  await _wait(400);
}

void _say(String text, {bool top = true}) =>
    _caption.value = (text: text, top: top);

Future<void> _wait(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

// ─── Finding things on screen ────────────────────────────────────────────────

typedef _Test = bool Function(Widget widget);

_Test _tooltip(String message) =>
    (w) => w is IconButton && w.tooltip == message;

/// The last match, which is the one on the topmost screen.
Element _find(_Test test) {
  Element? found;
  void visit(Element element) {
    if (test(element.widget)) found = element;
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  if (found == null) {
    // make.py looks for this line and fails.
    debugPrint('DEMO FAILED: nothing on screen matched');
    throw StateError('nothing on screen matched');
  }
  return found!;
}

Offset _centerOf(_Test test) {
  final box = _find(test).renderObject! as RenderBox;
  return box.localToGlobal(box.size.center(Offset.zero));
}

// ─── Touches and typing ──────────────────────────────────────────────────────

int _pointer = 0;
final _clock = Stopwatch()..start();

void _send(PointerEvent event) =>
    GestureBinding.instance.handlePointerEvent(event);

Future<void> _tap(Offset at) async {
  final id = ++_pointer;
  _finger.value = at;
  _send(
    PointerDownEvent(pointer: id, position: at, timeStamp: _clock.elapsed),
  );
  await _wait(120);
  _send(PointerUpEvent(pointer: id, position: at, timeStamp: _clock.elapsed));
  await _wait(180);
  _finger.value = null;
}

Future<void> _tapTile(String label) => _tap(
  _centerOf((w) => w is CounterTile && w.counter.label == label),
);

Future<void> _tapText(String text) =>
    _tap(_centerOf((w) => w is Text && w.data == text));

Future<void> _drag(Offset from, Offset to, int milliseconds) async {
  final id = ++_pointer;
  var last = from;
  _send(
    PointerDownEvent(
      pointer: id,
      position: from,
      timeStamp: _clock.elapsed,
      kind: PointerDeviceKind.touch,
    ),
  );
  final steps = milliseconds ~/ 16;
  for (var i = 1; i <= steps; i++) {
    await _wait(16);
    final at = Offset.lerp(from, to, Curves.easeInOut.transform(i / steps))!;
    _finger.value = at;
    _send(
      PointerMoveEvent(
        pointer: id,
        position: at,
        delta: at - last,
        timeStamp: _clock.elapsed,
      ),
    );
    last = at;
  }
  // Rest before lifting, so the list does not fly on.
  await _wait(120);
  _send(PointerUpEvent(pointer: id, position: to, timeStamp: _clock.elapsed));
  _finger.value = null;
}

Future<void> _type(String text) async {
  final field =
      (_find((w) => w is EditableText) as StatefulElement).state
          as EditableTextState;
  for (var i = 1; i <= text.length; i++) {
    field.updateEditingValue(
      TextEditingValue(
        text: text.substring(0, i),
        selection: TextSelection.collapsed(offset: i),
      ),
    );
    await _wait(70);
  }
}

// ─── Captions and the finger ─────────────────────────────────────────────────

class _Overlay extends StatelessWidget {
  const _Overlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _caption,
              builder: (context, caption, _) => caption == null
                  ? const SizedBox()
                  : Align(
                      alignment: caption.top
                          ? Alignment.topLeft
                          : Alignment.bottomCenter,
                      child: Padding(
                        padding: caption.top
                            ? const EdgeInsets.only(left: 12, top: 66)
                            : const EdgeInsets.only(bottom: 44),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xEB1B2428),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0x59FFFFFF)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            child: Text(
                              caption.text,
                              style: const TextStyle(
                                fontFamily: 'CupertinoSystemText',
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _finger,
              builder: (context, at, _) => at == null
                  ? const SizedBox()
                  : Stack(
                      children: [
                        Positioned(
                          left: at.dx - 24,
                          top: at.dy - 24,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x66808890),
                              border: Border.all(
                                color: const Color(0xCCFFFFFF),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _slate,
              builder: (context, show, _) => show
                  ? const ColoredBox(
                      color: Color(0xFFFF00FF),
                      // Keeps frames coming: a still last frame is not saved.
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  : const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}
