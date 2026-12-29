import 'dart:async';

import 'package:flutter/material.dart';

import 'time_format.dart';

/// "5 min ago" that keeps itself up to date, without redrawing anything else.
/// With no [time] it shows [fallback], and still takes up its line.
class TimeSinceText extends StatefulWidget {
  const TimeSinceText(
    this.time, {
    super.key,
    this.prefix = '',
    this.fallback = '',
    this.style,
    this.maxLines = 1,
  });

  final DateTime? time;
  final String prefix;
  final String fallback;
  final TextStyle? style;
  final int maxLines;

  @override
  State<TimeSinceText> createState() => _TimeSinceTextState();
}

class _TimeSinceTextState extends State<TimeSinceText> {
  late final Timer _timer;
  String _shown = '';

  String get _text => widget.time == null
      ? widget.fallback
      : '${widget.prefix}${timeSince(widget.time)}';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_text != _shown) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _shown = _text;
    return Text(
      _shown,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
