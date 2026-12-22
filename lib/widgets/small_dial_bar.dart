import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/dial/dial_painter.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/screens/home_page.dart';
import 'package:weathur_app/services.dart';
import 'package:weathur_app/theme/app_theme.dart';

/// Keeps the chosen hour in view, with a small copy of the dial, once the real
/// one has scrolled away. Tapping it goes back up.
class SmallDialBar extends StatelessWidget {
  const SmallDialBar({
    super.key,
    required this.app,
    required this.scroll,
    required this.dial,
    required this.onTap,
  });

  /// Its height below the status bar.
  static double heightOf(BuildContext context) =>
      max(72, MediaQuery.textScalerOf(context).scale(38.2) + 2 * Space.s + 2);

  final AppServices app;
  final ScrollController scroll;

  /// On the real dial.
  final GlobalKey dial;
  final VoidCallback onTap;

  /// Whether the dial's centre has gone under where the bar goes. The bar is
  /// there or not, so the page can't come to rest with part of it showing.
  bool _isShown(BuildContext context) {
    final box = dial.currentContext?.findRenderObject() as RenderBox?;
    if (!scroll.hasClients || box == null || !box.hasSize) return false;
    // Where it sits in the page, which holds even before a jump is laid out.
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    final centre = top + box.size.height / 2 - scroll.offset;
    return scroll.offset > 0 &&
        centre < MediaQuery.viewPaddingOf(context).top + heightOf(context);
  }

  @override
  Widget build(BuildContext context) => ClipRect(
        child: AnimatedBuilder(
          animation: scroll,
          builder: (context, bar) => AnimatedSwitcher(
            duration: Motion.reduced(context) ? Duration.zero : Motion.turn,
            switchInCurve: Motion.curve,
            switchOutCurve: Motion.curve.flipped,
            transitionBuilder: (child, t) => SlideTransition(
              position:
                  t.drive(Tween(begin: const Offset(0, -1), end: Offset.zero)),
              child: child,
            ),
            child: _isShown(context) ? bar : const SizedBox.shrink(),
          ),
          child: _bar(context),
        ),
      );

  Widget _bar(BuildContext context) {
    final c = Shades.of(context), text = Theme.of(context).textTheme;
    final weather = app.weather, slot = weather.slot!;
    final day = slot.dayOffset == 0 ? '' : '${slot.dayLabel} ';
    final condition = slot.reading.condition;
    return Semantics(
      button: true,
      hint: 'Back to the dial',
      child: Material(
        key: const Key('small-dial'),
        color: c.paper,
        shape: Border(bottom: BorderSide(color: c.track)),
        child: InkWell(
          onTap: onTap,
          highlightColor: c.track,
          focusColor: c.track,
          child: SafeArea(
            bottom: false,
            child: Container(
              height: heightOf(context),
              padding: const EdgeInsets.fromLTRB(
                  Space.l, Space.s, Space.xl, Space.s),
              child: Row(children: [
                SizedBox.square(
                  dimension: 56,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: DialPainter(
                          DialLook.of(weather.window, weather.selected), c),
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cityName(app),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium),
                      Text(
                        [
                          '$day${hourLabel(slot.clockHour)}',
                          if (condition.isNotEmpty) condition,
                        ].join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m),
                Text(app.settings.units.temp(slot.reading.tempC),
                    style: text.headlineMedium),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes no room, but tells the page that [height] at its top gets covered from
/// here on, so whatever it scrolls into view lands below the bar.
class CoveredTop extends LeafRenderObjectWidget {
  const CoveredTop({super.key, required this.height});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCoveredTop(height);

  @override
  void updateRenderObject(
          BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderCoveredTop).height = height;
}

class _RenderCoveredTop extends RenderSliver {
  _RenderCoveredTop(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  void performLayout() =>
      geometry = SliverGeometry(maxScrollObstructionExtent: _height);
}
