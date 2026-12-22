import 'package:flutter/gestures.dart';

/// Claims a touch the moment it lands on the ring, so the page never scrolls
/// under it. Touches anywhere else are left for the page.
class RingRecognizer extends OneSequenceGestureRecognizer {
  RingRecognizer({super.debugOwner});

  late bool Function(Offset position) isOnRing;
  late void Function(Offset position) onDown;
  late void Function(Offset position) onMove;

  int? _pointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _pointer == null &&
      isOnRing(event.localPosition) &&
      super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    resolve(GestureDisposition.accepted);
    onDown(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) onMove(event.localPosition);
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _pointer = null;

  @override
  String get debugDescription => 'sun dial ring';
}
