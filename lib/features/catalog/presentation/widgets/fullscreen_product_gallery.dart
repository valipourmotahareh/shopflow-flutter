import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/product_details.dart';

class FullscreenProductGallery extends StatefulWidget {
  const FullscreenProductGallery({
    super.key,
    required this.images,
    required this.initialIndex,
  });

  final List<ProductImageReference> images;
  final int initialIndex;

  @override
  State<FullscreenProductGallery> createState() =>
      _FullscreenProductGalleryState();
}

class _FullscreenProductGalleryState extends State<FullscreenProductGallery> {
  late final PageController _pageController;
  late int _selectedIndex;
  bool _isZoomed = false;
  bool _multiTouch = false;
  int _resetGeneration = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex
        .clamp(0, widget.images.length - 1)
        .toInt();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  void _close() => Navigator.of(context).pop(_selectedIndex);

  void _swipeImage(double delta) {
    if (_isZoomed || _multiTouch || !_pageController.hasClients) return;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final next = _selectedIndex + ((delta > 0) == isRtl ? 1 : -1);
    if (next < 0 || next >= widget.images.length) return;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _resetZoom() {
    setState(() {
      _isZoomed = false;
      _multiTouch = false;
      _resetGeneration++;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'بستن گالری',
            onPressed: _close,
            icon: const Icon(Icons.close),
          ),
          title: Text(
            '${_selectedIndex + 1} / ${widget.images.length}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          actions: [
            if (_isZoomed)
              IconButton(
                tooltip: 'بازنشانی بزرگ‌نمایی',
                onPressed: _resetZoom,
                icon: const Icon(Icons.zoom_out_map),
              ),
          ],
        ),
        body: SafeArea(
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            physics: _isZoomed || _multiTouch
                ? const NeverScrollableScrollPhysics()
                : null,
            onPageChanged: (index) {
              setState(() {
                _selectedIndex = index;
                _isZoomed = false;
                _multiTouch = false;
                _resetGeneration++;
              });
            },
            itemBuilder: (context, index) => _ZoomableGalleryImage(
              key: ValueKey('zoom-page-${widget.images[index].id}'),
              reference: widget.images[index],
              active: index == _selectedIndex,
              resetGeneration: _resetGeneration,
              onZoomChanged: (zoomed) {
                if (index == _selectedIndex && _isZoomed != zoomed) {
                  setState(() => _isZoomed = zoomed);
                }
              },
              onMultiTouchChanged: (multiTouch) {
                if (index == _selectedIndex && _multiTouch != multiTouch) {
                  setState(() => _multiTouch = multiTouch);
                }
              },
              onHorizontalSwipe: _swipeImage,
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomableGalleryImage extends StatefulWidget {
  const _ZoomableGalleryImage({
    super.key,
    required this.reference,
    required this.active,
    required this.resetGeneration,
    required this.onZoomChanged,
    required this.onMultiTouchChanged,
    required this.onHorizontalSwipe,
  });

  final ProductImageReference reference;
  final bool active;
  final int resetGeneration;
  final ValueChanged<bool> onZoomChanged;
  final ValueChanged<bool> onMultiTouchChanged;
  final ValueChanged<double> onHorizontalSwipe;

  @override
  State<_ZoomableGalleryImage> createState() => _ZoomableGalleryImageState();
}

class _ZoomableGalleryImageState extends State<_ZoomableGalleryImage> {
  final _transformationController = TransformationController();
  final _pointers = <int>{};
  Offset _doubleTapPosition = Offset.zero;
  bool _isZoomed = false;
  bool _highResolution = false;
  bool _updatingWidget = false;
  bool _gestureHadMultiplePointers = false;
  Offset _singleFingerDelta = Offset.zero;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_syncZoom);
  }

  @override
  void didUpdateWidget(_ZoomableGalleryImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.resetGeneration != widget.resetGeneration) {
      _pointers.clear();
      _gestureHadMultiplePointers = false;
      _singleFingerDelta = Offset.zero;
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

  void _trackPointer(PointerEvent event, {required bool down}) {
    if (down) {
      _pointers.add(event.pointer);
    } else {
      _pointers.remove(event.pointer);
    }
    if (_pointers.length > 1) _gestureHadMultiplePointers = true;
    if (widget.active) widget.onMultiTouchChanged(_pointers.length > 1);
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
              1600,
              max(
                1,
                (max(constraints.maxWidth, constraints.maxHeight) *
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
          onPointerDown: (event) => _trackPointer(event, down: true),
          onPointerUp: (event) => _trackPointer(event, down: false),
          onPointerCancel: (event) => _trackPointer(event, down: false),
          child: InteractiveViewer(
            transformationController: _transformationController,
            minScale: 1,
            maxScale: 4,
            panEnabled: _isZoomed,
            onInteractionStart: (_) {
              _singleFingerDelta = Offset.zero;
              _gestureHadMultiplePointers = _pointers.length > 1;
            },
            onInteractionUpdate: (details) {
              if (!_isZoomed && !_gestureHadMultiplePointers) {
                _singleFingerDelta += details.focalPointDelta;
              }
            },
            onInteractionEnd: (_) {
              if (_isZoomed && !_highResolution) {
                setState(() => _highResolution = true);
              } else if (!_isZoomed &&
                  !_gestureHadMultiplePointers &&
                  _singleFingerDelta.dx.abs() > 60 &&
                  _singleFingerDelta.dx.abs() >
                      _singleFingerDelta.dy.abs() * 1.2 &&
                  widget.active) {
                widget.onHorizontalSwipe(_singleFingerDelta.dx);
              }
              _singleFingerDelta = Offset.zero;
            },
            child: Semantics(
              label: widget.reference.label,
              image: true,
              child: SizedBox.expand(
                child: Image(
                  key: ValueKey(widget.reference.id),
                  image: ResizeImage(
                    AssetImage(widget.reference.assetPath),
                    width: decodeEdge,
                    height: decodeEdge,
                    policy: ResizeImagePolicy.fit,
                  ),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, synchronouslyLoaded) =>
                      frame == null ? placeholder : child,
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
