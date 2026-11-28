import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/navigation/app_destination.dart';
import '../../domain/models/product_query.dart';
import '../cubit/catalog_cubit.dart';
import '../cubit/catalog_state.dart';
import '../widgets/catalog_controls.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/catalog_product_grid.dart';
import '../widgets/catalog_results.dart';
import '../../../notifications/presentation/widgets/notification_inbox_button.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  static const _paginationThreshold = 400.0;
  static const _searchDelay = Duration(milliseconds: 350);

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

  void _searchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchDelay, () {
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
        _scrollController.position.extentAfter > _paginationThreshold) {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.appCatalogTitle),
      actions: [
        NotificationInboxButton(
          onPressed: () => AppNavigation.of(
            context,
          ).open(const SectionDestination(AppSection.notifications)),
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
              builder: (context, constraints) => CustomScrollView(
                key: const PageStorageKey('catalog-scroll'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                controller: _scrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: CatalogControls(
                      searchController: _searchController,
                      query: state.query,
                      onSearchChanged: _searchChanged,
                      onClearSearch: _clearSearch,
                      onOpenFilters: _openFilters,
                      onReset: _reset,
                      onQueryChanged: _updateQuery,
                    ),
                  ),
                  CatalogResultsHeader(state: state),
                  if (state.status is CatalogSuccess) ...[
                    CatalogProductGrid(
                      products: state.products,
                      width: constraints.maxWidth,
                    ),
                    CatalogPaginationFooter(hasMore: state.hasMore),
                  ] else
                    CatalogStatusView(status: state.status),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
