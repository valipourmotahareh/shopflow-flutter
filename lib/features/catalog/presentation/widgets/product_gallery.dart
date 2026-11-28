import '../../../../core/localization/localizations_context.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/models/product_details.dart';
import 'fullscreen_product_gallery.dart';

class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.images});

  final List<ProductImageReference> images;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _pageController = PageController();
  int _selectedIndex = 0;

  @override
  void didUpdateWidget(ProductGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images != widget.images) {
      _selectedIndex = widget.images.isEmpty
          ? 0
          : min(_selectedIndex, widget.images.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_selectedIndex);
        }
      });
    }
  }

  Future<void> _openFullscreen() async {
    final textDirection = Directionality.of(context);
    final index = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => Directionality(
          textDirection: textDirection,
          child: FullscreenProductGallery(
            images: widget.images,
            initialIndex: _selectedIndex,
          ),
        ),
      ),
    );
    if (!mounted || index == null || widget.images.isEmpty) return;
    final selected = index.clamp(0, widget.images.length - 1).toInt();
    if (_pageController.hasClients) _pageController.jumpToPage(selected);
    setState(() => _selectedIndex = selected);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(child: Text(context.l10n.catalogEmptyGallery)),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final height = min(320.0, max(220.0, constraints.maxWidth * 0.72));
            final decodeEdge = min(
              1200,
              max(
                1,
                (MediaQuery.sizeOf(context).width *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
              ),
            );
            final placeholder = ColoredBox(
              color: colorScheme.surfaceContainerLow,
              child: Center(
                child: Icon(
                  Icons.image_outlined,
                  size: 40,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            );

            return SizedBox(
              height: height,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: PageView.builder(
                      controller: _pageController,
                      allowImplicitScrolling: true,
                      itemCount: widget.images.length,
                      onPageChanged: (index) =>
                          setState(() => _selectedIndex = index),
                      itemBuilder: (context, index) {
                        final reference = widget.images[index];
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _openFullscreen,
                          child: Semantics(
                            button: true,
                            label: context.l10n.catalogFullscreenLabel(
                              reference.label,
                            ),
                            child: Image(
                              key: ValueKey(reference.id),
                              image: ResizeImage(
                                AssetImage(reference.assetPath),
                                width: decodeEdge,
                                height: decodeEdge,
                                policy: ResizeImagePolicy.fit,
                              ),
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                              frameBuilder:
                                  (
                                    context,
                                    child,
                                    frame,
                                    synchronouslyLoaded,
                                  ) => frame == null ? placeholder : child,
                              errorBuilder: (context, error, stackTrace) =>
                                  placeholder,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  PositionedDirectional(
                    end: 8,
                    bottom: 8,
                    child: IconButton.filledTonal(
                      tooltip: context.l10n.catalogFullscreen,
                      onPressed: _openFullscreen,
                      icon: const Icon(Icons.open_in_full),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          label: context.l10n.catalogImagePosition(
            _selectedIndex + 1,
            widget.images.length,
          ),
          child: Text(
            '${_selectedIndex + 1} / ${widget.images.length}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
