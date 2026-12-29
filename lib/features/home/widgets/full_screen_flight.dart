import 'package:flutter/rendering.dart';

import 'package:material_ui/material_ui.dart';

/// What the main page and full screen both show.
enum FullScreenText { symbol, name, or, other }

/// Moves shared text between the main page and full screen. Full screen's
/// copy does the moving: it starts over the page's copy, which hides meanwhile,
/// and grows into its own place. Text without a match fades instead.
class FullScreenFlight {
  FullScreenFlight({required this.progress, required this.fade});

  /// From the page at 0 to full screen at 1.
  final Animation<double> progress;

  /// How visible full screen's unmatched content is.
  final Animation<double> fade;

  /// Off when motion is reduced, which leaves only the fades.
  bool enabled = true;

  RenderObject? _root;
  final _page = <FullScreenText, _RenderFlightText>{};
  final _full = <FullScreenText, _RenderFlightText>{};

  Map<FullScreenText, _RenderFlightText> _side({required bool inFullScreen}) =>
      inFullScreen ? _full : _page;

  bool get _moving => progress.value > 0 && progress.value < 1;

  /// Where the text called [id] starts, relative to its place in full screen.
  ({Offset pageOrigin, Offset fullOrigin, double scale})? _match(
    FullScreenText id,
  ) {
    final page = _page[id]?._paragraph;
    final full = _full[id]?._paragraph;
    final root = _root;
    if (!enabled || page == null || full == null || root == null) return null;
    if (page.text.toPlainText() != full.text.toPlainText()) return null;

    final fullWidth = full.getMaxIntrinsicWidth(double.infinity);
    if (fullWidth <= 0) return null;
    final scale = page.getMaxIntrinsicWidth(double.infinity) / fullWidth;
    // Text that wraps differently cannot turn into its other self.
    if ((page.size.height / (full.size.height * scale) - 1).abs() > 0.15) {
      return null;
    }
    Offset origin(RenderBox box) =>
        box.localToGlobal(Offset.zero, ancestor: root);
    return (pageOrigin: origin(page), fullOrigin: origin(full), scale: scale);
  }
}

/// Tells the text inside which copy it is.
class FullScreenFlightScope extends InheritedWidget {
  const FullScreenFlightScope({
    super.key,
    required this.flight,
    required this.inFullScreen,
    required super.child,
  });

  final FullScreenFlight flight;
  final bool inFullScreen;

  @override
  bool updateShouldNotify(FullScreenFlightScope oldWidget) =>
      flight != oldWidget.flight || inFullScreen != oldWidget.inFullScreen;
}

/// The area the text moves across.
class FullScreenFlightArea extends SingleChildRenderObjectWidget {
  const FullScreenFlightArea({
    super.key,
    required this.flight,
    required super.child,
  });

  final FullScreenFlight flight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      flight._root = RenderProxyBox();
}

/// Text shown on both the main page and in full screen under the same [id].
class FullScreenFlightText extends SingleChildRenderObjectWidget {
  const FullScreenFlightText({
    super.key,
    required this.id,
    required super.child,
  });

  final FullScreenText id;

  FullScreenFlightScope? _scope(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FullScreenFlightScope>();

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFlightText(id, _scope(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFlightText).update(id, _scope(context));
}

class _RenderFlightText extends RenderProxyBox {
  _RenderFlightText(this._id, this._scope);

  FullScreenText _id;
  FullScreenFlightScope? _scope;

  void update(FullScreenText id, FullScreenFlightScope? scope) {
    if (id == _id &&
        scope?.flight == _scope?.flight &&
        scope?.inFullScreen == _scope?.inFullScreen) {
      return;
    }
    _leave();
    _id = id;
    _scope = scope;
    _join();
    markNeedsPaint();
  }

  void _join() {
    final scope = _scope;
    if (scope == null) return;
    scope.flight._side(inFullScreen: scope.inFullScreen)[_id] = this;
    scope.flight.progress.addListener(markNeedsPaint);
  }

  void _leave() {
    final scope = _scope;
    if (scope == null) return;
    final side = scope.flight._side(inFullScreen: scope.inFullScreen);
    if (side[_id] == this) side.remove(_id);
    scope.flight.progress.removeListener(markNeedsPaint);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _join();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  RenderParagraph? get _paragraph {
    RenderParagraph? found;
    void visit(RenderObject object) {
      if (found != null) return;
      if (object is RenderParagraph) {
        found = object;
      } else {
        object.visitChildren(visit);
      }
    }

    visitChildren(visit);
    return found;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final scope = _scope;
    // Built a frame before it moves, on top of the page's copy.
    if (scope != null &&
        scope.inFullScreen &&
        scope.flight.progress.value == 0) {
      return;
    }
    if (scope == null || !scope.flight._moving) {
      super.paint(context, offset);
      return;
    }

    final flight = scope.flight;
    final match = flight._match(_id);
    if (!scope.inFullScreen) {
      if (match == null) super.paint(context, offset);
      return;
    }
    if (match == null) {
      context.pushOpacity(
        offset,
        (flight.fade.value * 255).round(),
        super.paint,
      );
      return;
    }

    final progress = flight.progress.value;
    final scale = 1 + (match.scale - 1) * (1 - progress);
    final toRoot = localToGlobal(Offset.zero, ancestor: flight._root);
    final own = match.fullOrigin - toRoot;
    final now =
        Offset.lerp(match.pageOrigin, match.fullOrigin, progress)! - toRoot;
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.translationValues(
        now.dx - own.dx * scale,
        now.dy - own.dy * scale,
        0,
      )..scaleByDouble(scale, scale, 1, 1),
      super.paint,
    );
  }
}
