import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/product_details.dart';

class ZoomableGalleryImage extends StatefulWidget {
  const ZoomableGalleryImage({
    super.key,
    required this.reference,
    required this.active,
    required this.resetGeneration,
    required this.onZoomChanged,
    required this.onHorizontalSwipe,
  });

  final ProductImageReference reference;
  final bool active;
  final int resetGeneration;
  final ValueChanged<bool> onZoomChanged;
  final ValueChanged<double> onHorizontalSwipe;

  @override
  State<ZoomableGalleryImage> createState() => _ZoomableGalleryImageState();
}

class _ZoomableGalleryImageState extends State<ZoomableGalleryImage> {
  final _transformationController = TransformationController();
  final _pointers = <int>{};
  Offset _doubleTapPosition = Offset.zero;
  bool _isZoomed = false;
  bool _highResolution = false;
  bool _updatingWidget = false;
  bool _gestureHadMultiplePointers = false;
  Offset? _swipeStart;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_syncZoom);
  }

  @override
  void didUpdateWidget(ZoomableGalleryImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.resetGeneration != widget.resetGeneration) {
      _pointers.clear();
      _gestureHadMultiplePointers = false;
      _swipeStart = null;
      _highResolution = false;
      _isZoomed = false;
      _updatingWidget = true;
      _transformationController.value = Matrix4.identity();
      _updatingWidget = false;
    }
  }

  void _syncZoom() {
    if (_updatingWidget) return;
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (_isZoomed == zoomed) return;
    setState(() {
      _isZoomed = zoomed;
      if (!zoomed) _highResolution = false;
    });
    if (widget.active) widget.onZoomChanged(zoomed);
  }

  void _toggleDoubleTap() {
    if (_isZoomed) {
      _transformationController.value = Matrix4.identity();
      return;
    }
    const scale = 2.5;
    _transformationController.value = Matrix4.identity()
      ..translateByDouble(
        -_doubleTapPosition.dx * (scale - 1),
        -_doubleTapPosition.dy * (scale - 1),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
    setState(() => _highResolution = true);
  }

  void _pointerDown(PointerDownEvent event) {
    if (_pointers.isEmpty) {
      _swipeStart = event.position;
      _gestureHadMultiplePointers = false;
    }
    _pointers.add(event.pointer);
    if (_pointers.length > 1) _gestureHadMultiplePointers = true;
  }

  void _pointerUp(PointerUpEvent event) {
    final start = _swipeStart;
    if (_pointers.length == 1 &&
        !_gestureHadMultiplePointers &&
        !_isZoomed &&
        widget.active &&
        start != null) {
      final delta = event.position - start;
      if (delta.dx.abs() > 60 && delta.dx.abs() > delta.dy.abs() * 1.2) {
        widget.onHorizontalSwipe(delta.dx);
      }
    }
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      _swipeStart = null;
      _gestureHadMultiplePointers = false;
    }
  }

  void _pointerCancel(PointerCancelEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      _swipeStart = null;
      _gestureHadMultiplePointers = false;
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final decodeEdge = _highResolution
          ? 1600
          : min(
              1200,
              max(
                1,
                (MediaQuery.sizeOf(context).width *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
              ),
            );
      final colorScheme = Theme.of(context).colorScheme;
      final placeholder = Center(
        child: Icon(
          Icons.image_outlined,
          size: 48,
          color: colorScheme.onSurfaceVariant,
        ),
      );

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTapDown: (details) =>
            _doubleTapPosition = details.localPosition,
        onDoubleTap: _toggleDoubleTap,
        child: Listener(
          onPointerDown: _pointerDown,
          onPointerUp: _pointerUp,
          onPointerCancel: _pointerCancel,
          child: InteractiveViewer(
            transformationController: _transformationController,
            minScale: 1,
            maxScale: 4,
            panEnabled: _isZoomed,
            onInteractionEnd: (_) {
              if (_transformationController.value.getMaxScaleOnAxis() >= 1.5 &&
                  !_highResolution) {
                setState(() => _highResolution = true);
              }
            },
            child: Semantics(
              label: widget.reference.label,
              image: true,
              child: SizedBox.expand(
                child: Image(
                  key: ValueKey(widget.reference.id),
                  gaplessPlayback: true,
                  image: ResizeImage(
                    AssetImage(widget.reference.assetPath),
                    width: decodeEdge,
                    height: decodeEdge,
                    policy: ResizeImagePolicy.fit,
                  ),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, synchronouslyLoaded) =>
                      frame == null
                      ? ColoredBox(
                          color: colorScheme.surfaceContainerLow,
                          child: child,
                        )
                      : child,
                  errorBuilder: (context, error, stackTrace) => placeholder,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
