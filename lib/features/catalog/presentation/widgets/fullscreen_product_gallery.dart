import '../../../../core/localization/localizations_context.dart';

import 'package:flutter/material.dart';

import '../../domain/models/product_details.dart';
import 'zoomable_gallery_image.dart';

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
    if (_isZoomed || !_pageController.hasClients) return;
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
            tooltip: context.l10n.catalogCloseGallery,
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
                tooltip: context.l10n.catalogResetZoom,
                onPressed: _resetZoom,
                icon: const Icon(Icons.zoom_out_map),
              ),
          ],
        ),
        body: SafeArea(
          child: PageView.builder(
            controller: _pageController,
            allowImplicitScrolling: true,
            itemCount: widget.images.length,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (index) {
              setState(() {
                _selectedIndex = index;
                _isZoomed = false;
                _resetGeneration++;
              });
            },
            itemBuilder: (context, index) => ZoomableGalleryImage(
              key: ValueKey(
                'zoom-page-${widget.images[index].id}:${widget.images[index].assetPath}',
              ),
              reference: widget.images[index],
              active: index == _selectedIndex,
              resetGeneration: _resetGeneration,
              onZoomChanged: (zoomed) {
                if (index == _selectedIndex && _isZoomed != zoomed) {
                  setState(() => _isZoomed = zoomed);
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
