import 'dart:async';

import 'package:flutter/gestures.dart';

/// Follows one finger across a group of options without keeping it from
/// scrolling the page.
///
/// Where [mayScroll] says the page can move, a finger that sets off up or down
/// scrolls it. Setting off sideways or resting first starts a slide, which then
/// follows the finger any way it goes. A tap slides to a single option. On a
/// page that cannot move, the slide starts at the first touch.
class SlideGestureRecognizer extends OneSequenceGestureRecognizer {
  SlideGestureRecognizer({super.debugOwner});

  static const _restBeforeSlide = Duration(milliseconds: 180);
  static const _slop = 8.0;

  late bool Function() mayScroll;
  late void Function() onStart;
  late void Function(Offset position) onMove;
  late void Function() onEnd;

  int? _pointer;
  Offset _origin = Offset.zero;
  Offset _position = Offset.zero;
  Timer? _rest;
  bool _sliding = false;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _pointer == null && super.isPointerAllowed(event);

  /// A second finger leaves the first one's gesture alone.
  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _origin = _position = event.position;
    if (mayScroll()) {
      _rest = Timer(_restBeforeSlide, _slide);
    } else {
      _slide();
    }
  }

  void _slide() {
    if (_sliding || _pointer == null) return;
    _rest?.cancel();
    _sliding = true;
    resolve(GestureDisposition.accepted);
    onStart();
    onMove(_position);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      _position = event.position;
      if (_sliding) {
        onMove(_position);
      } else {
        final moved = _position - _origin;
        if (moved.distance < _slop) return;
        if (moved.dx.abs() > moved.dy.abs()) {
          _slide();
        } else {
          resolve(GestureDisposition.rejected);
        }
      }
    } else if (event is PointerUpEvent) {
      _slide();
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      if (!_sliding) resolve(GestureDisposition.rejected);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    if (pointer == _pointer) stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _finish();

  void _finish() {
    _rest?.cancel();
    _rest = null;
    _pointer = null;
    if (!_sliding) return;
    _sliding = false;
    onEnd();
  }

  @override
  void dispose() {
    _finish();
    super.dispose();
  }

  @override
  String get debugDescription => 'slide';
}
