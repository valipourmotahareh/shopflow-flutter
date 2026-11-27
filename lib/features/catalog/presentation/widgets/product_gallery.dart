import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/product_details.dart';

class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.images});

  final List<ProductImageReference> images;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _pageController = PageController();
  final _transformationController = TransformationController();
  int _selectedIndex = 0;
  bool _isZoomed = false;
  int? _highResolutionIndex;
  int _pointerCount = 0;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_updateZoom);
  }

  void _updateZoom() {
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed) {
      setState(() {
        _isZoomed = zoomed;
        if (!zoomed) _highResolutionIndex = null;
      });
    }
  }

  void _resetZoom() => _transformationController.value = Matrix4.identity();

  Future<void> _showImage(int index) async {
    _resetZoom();
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return const SizedBox(
        height: 240,
        child: Center(child: Text('تصویری در دسترس نیست.')),
      );
    }

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final size = min(constraints.maxWidth, 420.0);
            final decodeEdge = min(
              1600,
              max(1, (size * MediaQuery.devicePixelRatioOf(context)).ceil()),
            );
            final placeholder = ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Center(child: Icon(Icons.image_outlined, size: 56)),
            );

            return SizedBox(
              height: size,
              child: ClipRect(
                child: Listener(
                  onPointerDown: (_) => setState(() => _pointerCount++),
                  onPointerUp: (_) => setState(() => _pointerCount--),
                  onPointerCancel: (_) => setState(() => _pointerCount--),
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: 1,
                    maxScale: 4,
                    panEnabled: _isZoomed,
                    // Upgrade only the selected image, once the pinch settles.
                    onInteractionEnd: (_) {
                      if (_isZoomed && _highResolutionIndex != _selectedIndex) {
                        setState(() => _highResolutionIndex = _selectedIndex);
                      }
                    },
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: widget.images.length,
                      // Let the scale recognizer own two-finger gestures before
                      // the scrollable can claim a horizontal drag.
                      physics: _isZoomed || _pointerCount > 1
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      onPageChanged: (index) {
                        _resetZoom();
                        setState(() => _selectedIndex = index);
                      },
                      itemBuilder: (context, index) {
                        final reference = widget.images[index];
                        return Semantics(
                          label: reference.label,
                          image: true,
                          child: Image(
                            key: ValueKey(reference.id),
                            image: ResizeImage(
                              AssetImage(reference.assetPath),
                              width: _highResolutionIndex == index
                                  ? 1600
                                  : decodeEdge,
                              height: _highResolutionIndex == index
                                  ? 1600
                                  : decodeEdge,
                              policy: ResizeImagePolicy.fit,
                            ),
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                            frameBuilder:
                                (context, child, frame, synchronouslyLoaded) =>
                                    frame == null ? placeholder : child,
                            errorBuilder: (context, error, stackTrace) =>
                                placeholder,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'تصویر قبلی',
              onPressed: _selectedIndex > 0
                  ? () => _showImage(_selectedIndex - 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'تصویر ${_selectedIndex + 1} از ${widget.images.length}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            IconButton(
              tooltip: 'تصویر بعدی',
              onPressed: _selectedIndex + 1 < widget.images.length
                  ? () => _showImage(_selectedIndex + 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
          ],
        ),
        Text(
          'برای بزرگ‌نمایی از دو انگشت استفاده کنید.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        TextButton.icon(
          onPressed: _isZoomed ? _resetZoom : null,
          icon: const Icon(Icons.zoom_out_map),
          label: const Text('بازنشانی بزرگ‌نمایی'),
        ),
      ],
    );
  }
}
