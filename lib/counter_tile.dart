import 'package:flutter/material.dart';

import 'models.dart';
import 'palette.dart';
import 'time_format.dart';
import 'time_since_text.dart';

/// A large button: tapping anywhere on it adds one.
class CounterTile extends StatefulWidget {
  const CounterTile({
    super.key,
    required this.counter,
    required this.onTap,
    required this.onReset,
    required this.onMore,
  });

  final Counter counter;
  final VoidCallback onTap;
  final VoidCallback onReset;
  final VoidCallback onMore;

  /// Tile height, growing with the user's text size.
  static double heightFor(BuildContext context) =>
      56 + MediaQuery.textScalerOf(context).scale(92);

  @override
  State<CounterTile> createState() => _CounterTileState();
}

class _CounterTileState extends State<CounterTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final counter = widget.counter;
    final textTheme = Theme.of(context).textTheme;
    final style = tileStyle(counter.colorIndex, Theme.of(context).brightness);
    final foreground = style.foreground;
    final small = textTheme.bodySmall?.copyWith(color: foreground);

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: const Duration(milliseconds: 90),
      child: Material(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: [
                counter.label,
                '${counter.count}',
                if (counter.lastPressed != null)
                  'last ${timeSince(counter.lastPressed)}',
              ].join(', '),
              onTapHint: 'add one',
              excludeSemantics: true,
              onTap: widget.onTap,
              onLongPress: widget.onMore,
              child: InkWell(
                onTap: widget.onTap,
                onLongPress: widget.onMore,
                onHighlightChanged: (value) => setState(() => _pressed = value),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 28),
                        child: Text(
                          counter.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${counter.count}',
                            style: textTheme.displayMedium?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Room for the reset button.
                      Padding(
                        padding: const EdgeInsets.only(right: 30),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TimeSinceText(counter.lastPressed, style: small),
                            Text(
                              'All time ${counter.allTimeCount}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: small,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Options for ${counter.label}',
                icon: Icon(Icons.more_horiz, color: foreground),
                onPressed: widget.onMore,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Reset ${counter.label}',
                icon: Icon(Icons.restart_alt, color: foreground),
                onPressed: widget.onReset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
