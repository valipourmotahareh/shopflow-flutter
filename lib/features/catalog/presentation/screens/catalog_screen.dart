import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/product_query.dart';
import '../cubit/catalog_cubit.dart';
import '../cubit/catalog_state.dart';
import '../widgets/catalog_controls.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/product_card.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _scrollController = ScrollController();
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<CatalogCubit>().state.query.search ?? '',
    );
    _scrollController.addListener(_loadNearEnd);
  }

  void _searchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _updateQuery(context.read<CatalogCubit>().state.query);
    });
  }

  void _updateQuery(ProductQuery query) {
    _searchDebounce?.cancel();
    final cubit = context.read<CatalogCubit>();
    final search = _searchController.text.trim();
    final next = query.copyWith(search: search, clearSearch: search.isEmpty);
    if (next.copyWith(page: 1) == cubit.state.query.copyWith(page: 1) &&
        cubit.state.status is! CatalogFailure) {
      return;
    }
    unawaited(cubit.updateQuery(next));
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _clearSearch() {
    setState(_searchController.clear);
    _updateQuery(context.read<CatalogCubit>().state.query);
  }

  void _reset() {
    _searchDebounce?.cancel();
    setState(_searchController.clear);
    unawaited(context.read<CatalogCubit>().updateQuery(const ProductQuery()));
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final query = await showModalBottomSheet<ProductQuery>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          CatalogFilterSheet(query: context.read<CatalogCubit>().state.query),
    );
    if (!mounted || query == null) return;
    _updateQuery(query);
  }

  void _loadNearEnd() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > 400) {
      return;
    }
    final cubit = context.read<CatalogCubit>();
    if (cubit.state.status is CatalogSuccess &&
        cubit.state.paginationStatus is PaginationIdle &&
        cubit.state.hasMore) {
      unawaited(cubit.loadMore());
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('محصولات'),
        actions: [
          IconButton(
            tooltip: 'علاقه‌مندی‌ها',
            onPressed: () => Navigator.of(context).pushNamed('/favorites'),
            icon: const Icon(Icons.favorite_border),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<CatalogCubit, CatalogState>(
          builder: (context, state) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = (constraints.maxWidth - 36) / 2;
                  final cardHeight =
                      cardWidth * 0.8 +
                      // Reserve a scaled category line in addition to the name,
                      // wrapped price, availability and existing cart action.
                      MediaQuery.textScalerOf(context).scale(224) +
                      40;
                  return CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      SliverToBoxAdapter(
                        child: CatalogControls(
                          searchController: _searchController,
                          query: state.query,
                          loadedCount: state.products.length,
                          onSearchChanged: _searchChanged,
                          onClearSearch: _clearSearch,
                          onOpenFilters: _openFilters,
                          onReset: _reset,
                          onQueryChanged: _updateQuery,
                        ),
                      ),
                      if (state.status is CatalogSuccess) ...[
                        SliverPadding(
                          padding: const EdgeInsets.all(12),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: cardHeight,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => ProductCard(
                                key: ValueKey(state.products[index].id),
                                product: state.products[index],
                                onTap: () => Navigator.of(context).pushNamed(
                                  '/products/${Uri.encodeComponent(state.products[index].id)}',
                                ),
                              ),
                              childCount: state.products.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            child: switch (state.paginationStatus) {
                              PaginationLoading() => const Center(
                                child: CircularProgressIndicator(
                                  semanticsLabel: 'بارگذاری محصولات بیشتر',
                                ),
                              ),
                              PaginationFailure(:final message) => Column(
                                children: [
                                  Text(message, textAlign: TextAlign.center),
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                    onPressed: context
                                        .read<CatalogCubit>()
                                        .loadMore,
                                    child: const Text(
                                      'تلاش دوباره برای محصولات بیشتر',
                                    ),
                                  ),
                                ],
                              ),
                              PaginationIdle() =>
                                state.hasMore
                                    ? OutlinedButton(
                                        onPressed: context
                                            .read<CatalogCubit>()
                                            .loadMore,
                                        child: const Text(
                                          'بارگذاری محصولات بیشتر',
                                        ),
                                      )
                                    : const Text(
                                        'همهٔ محصولات نمایش داده شد.',
                                        textAlign: TextAlign.center,
                                      ),
                            },
                          ),
                        ),
                      ] else
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: switch (state.status) {
                                CatalogInitial() || CatalogLoading() =>
                                  const CircularProgressIndicator(
                                    semanticsLabel: 'بارگذاری محصولات',
                                  ),
                                CatalogEmpty() => const Text(
                                  'محصولی پیدا نشد.',
                                ),
                                CatalogFailure(:final message) => Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(message, textAlign: TextAlign.center),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      onPressed: context
                                          .read<CatalogCubit>()
                                          .loadInitial,
                                      child: const Text('تلاش دوباره'),
                                    ),
                                  ],
                                ),
                                CatalogSuccess() => const SizedBox.shrink(),
                              },
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
