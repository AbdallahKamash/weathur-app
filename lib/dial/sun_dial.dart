import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weathur_app/dial/dial_painter.dart';
import 'package:weathur_app/dial/ring_recognizer.dart';
import 'package:weathur_app/logic/dial_geometry.dart';
import 'package:weathur_app/logic/hour_window.dart';
import 'package:weathur_app/logic/units.dart';
import 'package:weathur_app/theme/app_theme.dart';

export 'package:weathur_app/dial/dial_painter.dart'
    show discRadius, moonBiteAngle, ringInner;

/// A sun with a ray for each hour. Drag around the ring, or tap it, to look at
/// another hour.
class SunDial extends StatefulWidget {
  const SunDial({
    super.key,
    required this.window,
    required this.selected,
    required this.units,
    required this.onSelect,
  });

  final HourWindow window;
  final int selected;
  final Units units;
  final ValueChanged<int> onSelect;

  @override
  State<SunDial> createState() => _SunDialState();
}

class _SunDialState extends State<SunDial> with TickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: Motion.turn);
  late final _open = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  DialLook? _from, _to;
  double _size = 0;
  SeamDrag? _drag;
  int _dragged = 0;

  List<HourSlot> get _slots => widget.window.slots;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_to == null) _retarget();
    if (Motion.reduced(context)) {
      _open.value = 1;
      _turn.value = 1;
    } else if (_open.isDismissed) {
      _open.forward();
    }
  }

  @override
  void didUpdateWidget(SunDial old) {
    super.didUpdateWidget(old);
    if (old.window != widget.window || old.selected != widget.selected) {
      _retarget();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    _open.dispose();
    super.dispose();
  }

  DialLook get _look => _from == null || _turn.isCompleted
      ? _to!
      : DialLook.lerp(_from!, _to!, Motion.curve.transform(_turn.value));

  void _retarget() {
    final next = DialLook.of(widget.window, widget.selected);
    final jump = _to == null || Motion.reduced(context);
    _from = jump ? null : _look;
    _to = next;
    if (jump) {
      _turn.value = 1;
    } else {
      _turn.forward(from: 0);
    }
  }

  Offset _fromCentre(Offset p) => p - Offset(_size / 2, _size / 2);

  bool _isOnRing(Offset p) {
    final d = _fromCentre(p).distance / (_size / 2);
    return d >= ringInner && d <= 1.04;
  }

  double _angle(Offset p) {
    final o = _fromCentre(p);
    return touchAngle(o.dx, o.dy);
  }

  void _down(Offset p) {
    _drag = null;
    final i = nearestSlot(_angle(p), _slots);
    if (i == null) return;
    _drag = SeamDrag(i, angleOf(_slots[i].clockHour), _slots.length);
    _dragged = widget.selected;
    _pick(i);
  }

  void _move(Offset p) {
    final drag = _drag;
    // Too close to the centre, a small move would spin through many hours.
    if (drag == null || _fromCentre(p).distance < _size * 0.12) return;
    _pick(drag.update(_angle(p)));
  }

  void _pick(int i) {
    if (i == _dragged || i < 0 || i >= _slots.length) return;
    _dragged = i;
    HapticFeedback.selectionClick();
    widget.onSelect(i);
  }

  String _spoken(int i) {
    final s = _slots[i], r = s.reading;
    final temp = r.tempC == null
        ? 'temperature unknown'
        : '${widget.units.temp(r.tempC).replaceAll('°', '')} degrees';
    return [
      slotLabel(s),
      temp,
      if (r.condition.isNotEmpty) r.condition.toLowerCase(),
      if (r.rainChance != null) '${r.rainChance}% rain',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.selected, last = _slots.length - 1;
    return Semantics(
      container: true,
      slider: true,
      label: 'Hour',
      value: _spoken(i),
      increasedValue: i < last ? _spoken(i + 1) : null,
      decreasedValue: i > 0 ? _spoken(i - 1) : null,
      onIncrease: i < last ? () => widget.onSelect(i + 1) : null,
      onDecrease: i > 0 ? () => widget.onSelect(i - 1) : null,
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, box) {
          final edges = MediaQuery.systemGestureInsetsOf(context);
          final screen = MediaQuery.sizeOf(context).width;
          _size = [
            box.maxWidth,
            box.maxHeight,
            // Clear of the edges, where Android listens for Back.
            screen - 2 * max(edges.left, edges.right),
            420.0,
          ].reduce(min);
          return Center(
            heightFactor: 1,
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                RingRecognizer:
                    GestureRecognizerFactoryWithHandlers<RingRecognizer>(
                  () => RingRecognizer(debugOwner: this),
                  (r) => r
                    ..isOnRing = _isOnRing
                    ..onDown = _down
                    ..onMove = _move,
                ),
              },
              child: SizedBox.square(
                key: const Key('dial-face'),
                dimension: _size,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_turn, _open]),
                  builder: (context, child) => CustomPaint(
                    painter: DialPainter(_look, Shades.of(context),
                        opened: _open.value),
                    child: child,
                  ),
                  child: _Centre(
                      slot: _slots[i], units: widget.units, size: _size),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Centre extends StatelessWidget {
  const _Centre({required this.slot, required this.units, required this.size});

  final HourSlot slot;
  final Units units;
  final double size;

  @override
  Widget build(BuildContext context) {
    final paper = Shades.of(context).paper;
    final text = Theme.of(context).textTheme;
    final disc = size * discRadius;
    return Center(
      child: SizedBox(
        width: disc * 0.76,
        height: disc * 0.78,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (slot.dayOffset != 0)
              Text(slot.dayLabel,
                  style: text.labelMedium!.copyWith(color: paper)),
            Text(hourLabel(slot.clockHour),
                style: text.titleMedium!.copyWith(color: paper)),
            Text(units.temp(slot.reading.tempC),
                style: text.displayLarge!
                    .copyWith(color: paper, fontSize: max(40, disc * 0.34))),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: disc * 0.76),
              child: Text(
                slot.reading.condition.isEmpty ? '-' : slot.reading.condition,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium!.copyWith(color: paper, height: 1.15),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
