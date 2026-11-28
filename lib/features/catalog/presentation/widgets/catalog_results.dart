import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/localizations_context.dart';
import '../../../../core/localization/localized_message.dart';
import '../cubit/catalog_cubit.dart';
import '../cubit/catalog_state.dart';

class CatalogResultsHeader extends StatelessWidget {
  const CatalogResultsHeader({super.key, required this.state});

  final CatalogState state;

  @override
  Widget build(BuildContext context) {
    final label = switch (state.status) {
      CatalogSuccess() || CatalogEmpty() => context.l10n.catalogResultCount(
        state.totalCount,
        state.products.length,
      ),
      CatalogFailure() => context.l10n.catalogResultsUnavailable,
      _ => context.l10n.catalogLoadingResults,
    };
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ResultsHeader(
        extent: MediaQuery.textScalerOf(context).scale(16) + 24,
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                label,
                key: const ValueKey('catalog-loaded-count'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogPaginationFooter extends StatelessWidget {
  const CatalogPaginationFooter({super.key, required this.hasMore});

  final bool hasMore;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: BlocSelector<CatalogCubit, CatalogState, PaginationStatus>(
        selector: (state) => state.paginationStatus,
        builder: (context, status) => switch (status) {
          PaginationLoading() => Center(
            child: CircularProgressIndicator(
              semanticsLabel: context.l10n.catalogLoadMore,
            ),
          ),
          PaginationFailure(:final code) => Column(
            children: [
              Text(
                localizeMessage(context.l10n, code),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: context.read<CatalogCubit>().loadMore,
                child: Text(context.l10n.catalogRetryMore),
              ),
            ],
          ),
          PaginationIdle() =>
            hasMore
                ? OutlinedButton(
                    onPressed: context.read<CatalogCubit>().loadMore,
                    child: Text(context.l10n.catalogLoadMore),
                  )
                : Text(
                    context.l10n.catalogAllLoaded,
                    textAlign: TextAlign.center,
                  ),
        },
      ),
    ),
  );
}

class CatalogStatusView extends StatelessWidget {
  const CatalogStatusView({super.key, required this.status});

  final CatalogStatus status;

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: switch (status) {
          CatalogInitial() || CatalogLoading() => CircularProgressIndicator(
            semanticsLabel: context.l10n.catalogLoadingProducts,
          ),
          CatalogEmpty() => Text(context.l10n.catalogEmpty),
          CatalogFailure(:final code) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizeMessage(context.l10n, code),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: context.read<CatalogCubit>().loadInitial,
                child: Text(context.l10n.appRetry),
              ),
            ],
          ),
          CatalogSuccess() => const SizedBox.shrink(),
        },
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
