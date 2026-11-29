import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/app_localizations.dart';
import '../core/di/app_composition_root.dart';
import '../core/navigation/app_navigation.dart';
import '../core/theme/app_theme.dart';
import '../features/catalog/domain/repositories/product_repository.dart';

class ShopFlowApp extends StatefulWidget {
  const ShopFlowApp({
    super.key,
    this.createCompositionRoot,
    this.locale = const Locale('fa'),
  });

  final AppCompositionRoot Function(Locale locale)? createCompositionRoot;
  final Locale locale;

  @override
  State<ShopFlowApp> createState() => _ShopFlowAppState();
}

class _ShopFlowAppState extends State<ShopFlowApp> {
  late final AppCompositionRoot _compositionRoot;

  @override
  void initState() {
    super.initState();
    _compositionRoot =
        widget.createCompositionRoot?.call(widget.locale) ??
        AppCompositionRoot(locale: widget.locale);
    _compositionRoot.start(isMounted: () => mounted);
  }

  @override
  void dispose() {
    unawaited(_compositionRoot.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepositoryProvider<ProductRepository>.value(
        value: _compositionRoot.products,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _compositionRoot.auth),
            BlocProvider.value(value: _compositionRoot.cart),
            BlocProvider.value(value: _compositionRoot.favorites),
            BlocProvider.value(value: _compositionRoot.catalog),
            BlocProvider.value(value: _compositionRoot.notifications),
          ],
          child: MaterialApp(
            navigatorKey: _compositionRoot.navigatorKey,
            navigatorObservers: [_compositionRoot.router.routeHistory],
            title: 'ShopFlow',
            locale: widget.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => AppNavigation(
              open: _compositionRoot.router.open,
              authenticate: _compositionRoot.authentication.authenticate,
              favorite: _compositionRoot.favoriteAction.change,
              openNotification: _compositionRoot.notificationAction.open,
              child: Directionality(
                textDirection: widget.locale.languageCode == 'fa'
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            theme: buildShopFlowTheme(),
            onGenerateInitialRoutes: _compositionRoot.router.initialRoutes,
            onGenerateRoute: _compositionRoot.router.generateRoute,
          ),
        ),
      );
}
