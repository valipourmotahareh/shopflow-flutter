import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/localized_message.dart';
import '../../../../core/localization/localizations_context.dart';
import '../../domain/models/product_query.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/navigation/app_destination.dart';
import '../cubit/catalog_cubit.dart';
import '../cubit/catalog_state.dart';
import '../widgets/catalog_controls.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/product_card.dart';
import '../../../notifications/presentation/widgets/notification_inbox_button.dart';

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
    _searchController.clear();
    _updateQuery(context.read<CatalogCubit>().state.query);
  }

  void _reset() {
    _searchDebounce?.cancel();
    _searchController.clear();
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
    textDirection: Directionality.of(context),
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appCatalogTitle),
        actions: [
          NotificationInboxButton(
            onPressed: () {
              final navigation = AppNavigation.maybeOf(context);
              if (navigation != null) {
                navigation.open(
                  const SectionDestination(AppSection.notifications),
                );
              } else {
                Navigator.of(context).pushNamed('/notifications');
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<CatalogCubit, CatalogState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.query != current.query ||
              previous.totalCount != current.totalCount ||
              previous.hasMore != current.hasMore ||
              !identical(previous.products, current.products),
          builder: (context, state) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gridPadding = 12.0;
                  const gridSpacing = 12.0;
                  final availableWidth = constraints.maxWidth - gridPadding * 2;
                  final minCardWidth = math.max(
                    140.0,
                    MediaQuery.textScalerOf(context).scale(14) * 9.5,
                  );
                  final columns =
                      (availableWidth - gridSpacing) / 2 >= minCardWidth
                      ? 2
                      : 1;
                  final cardWidth =
                      (availableWidth - (columns - 1) * gridSpacing) / columns;
                  final cardHeight = ProductCard.heightFor(context, cardWidth);
                  return CustomScrollView(
                    key: const PageStorageKey('catalog-scroll'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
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
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _ResultsHeader(
                          extent:
                              MediaQuery.textScalerOf(context).scale(16) + 24,
                          child: ColoredBox(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  state.status is CatalogSuccess ||
                                          state.status is CatalogEmpty
                                      ? context.l10n.catalogResultCount(
                                          state.totalCount,
                                          state.products.length,
                                        )
                                      : state.status is CatalogFailure
                                      ? context.l10n.catalogResultsUnavailable
                                      : context.l10n.catalogLoadingResults,
                                  key: const ValueKey('catalog-loaded-count'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (state.status is CatalogSuccess) ...[
                        SliverPadding(
                          padding: const EdgeInsets.all(gridPadding),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: gridSpacing,
                                  crossAxisSpacing: gridSpacing,
                                  mainAxisExtent: cardHeight,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => ProductCard(
                                key: ValueKey(state.products[index].id),
                                product: state.products[index],
                                onTap: () {
                                  final productId = state.products[index].id;
                                  final navigation = AppNavigation.maybeOf(
                                    context,
                                  );
                                  if (navigation != null) {
                                    navigation.open(
                                      ProductDestination(productId),
                                    );
                                  } else {
                                    Navigator.of(context).pushNamed(
                                      '/products/${Uri.encodeComponent(productId)}',
                                    );
                                  }
                                },
                              ),
                              childCount: state.products.length,
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            child:
                                BlocSelector<
                                  CatalogCubit,
                                  CatalogState,
                                  PaginationStatus
                                >(
                                  selector: (state) => state.paginationStatus,
                                  builder: (context, pagination) =>
                                      switch (pagination) {
                                        PaginationLoading() => Center(
                                          child: CircularProgressIndicator(
                                            semanticsLabel:
                                                context.l10n.catalogLoadMore,
                                          ),
                                        ),
                                        PaginationFailure(:final code) =>
                                          Column(
                                            children: [
                                              Text(
                                                localizeMessage(
                                                  context.l10n,
                                                  code,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 8),
                                              OutlinedButton(
                                                onPressed: context
                                                    .read<CatalogCubit>()
                                                    .loadMore,
                                                child: Text(
                                                  context.l10n.catalogRetryMore,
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
                                                  child: Text(
                                                    context
                                                        .l10n
                                                        .catalogLoadMore,
                                                  ),
                                                )
                                              : Text(
                                                  context.l10n.catalogAllLoaded,
                                                  textAlign: TextAlign.center,
                                                ),
                                      },
                                ),
                          ),
                        ),
                      ] else
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: switch (state.status) {
                                CatalogInitial() ||
                                CatalogLoading() => CircularProgressIndicator(
                                  semanticsLabel:
                                      context.l10n.catalogLoadingProducts,
                                ),
                                CatalogEmpty() => Text(
                                  context.l10n.catalogEmpty,
                                ),
                                CatalogFailure(:final code) => Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      localizeMessage(context.l10n, code),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      onPressed: context
                                          .read<CatalogCubit>()
                                          .loadInitial,
                                      child: Text(context.l10n.appRetry),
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

class _ResultsHeader extends SliverPersistentHeaderDelegate {
  _ResultsHeader({required this.extent, required this.child});
  final double extent;
  final Widget child;
  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;
  @override
  bool shouldRebuild(_ResultsHeader oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.child != child;
}
