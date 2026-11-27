import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/telemetry/analytics.dart';
import 'core/telemetry/error_reporting.dart';
import 'core/telemetry/firebase_telemetry.dart';
import 'core/navigation/app_destination.dart';
import 'core/navigation/app_link_parser.dart';
import 'core/navigation/invalid_link_screen.dart';
import 'features/notifications/data/sources/demo_notifications.dart';
import 'features/notifications/presentation/screens/notifications_screen.dart';

import 'features/account/data/repositories/shared_preferences_auth_repository.dart';
import 'features/account/domain/repositories/auth_repository.dart';
import 'features/account/presentation/cubit/auth_cubit.dart';
import 'features/account/presentation/screens/account_screen.dart';
import 'features/account/presentation/widgets/auth_app_shell.dart';

import 'features/cart/data/repositories/shared_preferences_cart_repository.dart';
import 'features/cart/domain/repositories/cart_repository.dart';
import 'features/cart/presentation/cubit/cart_cubit.dart';
import 'features/cart/presentation/screens/cart_screen.dart';
import 'features/cart/presentation/widgets/cart_badge_button.dart';
import 'features/catalog/data/repositories/mock_product_repository.dart';
import 'features/catalog/data/sources/mock_product_details_source.dart';
import 'features/catalog/domain/repositories/product_repository.dart';
import 'features/catalog/presentation/cubit/catalog_cubit.dart';
import 'features/catalog/presentation/cubit/product_details_cubit.dart';
import 'features/catalog/presentation/screens/catalog_screen.dart';
import 'features/catalog/presentation/screens/product_details_screen.dart';
import 'features/favorites/data/repositories/shared_preferences_favorites_repository.dart';
import 'features/favorites/domain/repositories/favorites_repository.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/favorites/presentation/screens/favorites_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = await initializeTelemetry();
  if (telemetry.crashReportingAvailable) {
    installErrorReporting(telemetry.errorReporter);
  }
  runApp(MyApp(analytics: telemetry.analytics));
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.productRepository,
    this.favoritesRepository,
    this.authRepository,
    this.cartRepository,
    this.analytics = const Analytics(),
  });

  final ProductRepository? productRepository;
  final FavoritesRepository? favoritesRepository;
  final AuthRepository? authRepository;
  final CartRepository? cartRepository;
  final Analytics analytics;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _accountRouteOpen = false;
  bool _cartRouteOpen = false;

  Future<void> _openCart() async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null || _cartRouteOpen) return;
    _cartRouteOpen = true;
    try {
      await navigator.pushNamed('/cart');
    } finally {
      _cartRouteOpen = false;
    }
  }

  Future<void> _openAccount() async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null || _accountRouteOpen) return;
    _accountRouteOpen = true;
    try {
      await navigator.pushNamed('/account');
    } finally {
      _accountRouteOpen = false;
    }
  }

  AppDestination? _pendingDestination;

  @override
  void initState() {
    super.initState();
    // Observe before WidgetsApp so custom URI hosts survive warm-link delivery.
    WidgetsBinding.instance.addObserver(this);
    // Ingest deterministic local demo messages once per app session, not per
    // inbox build. These are local demo arrivals, not Firebase push deliveries.
    for (final notification in demoNotifications) {
      widget.analytics.track(
        AnalyticsEvent.notificationReceived,
        parameters: {
          'notification_id': notification.id,
          'notification_type': notification.type.name,
        },
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    _pendingDestination = parseAppLink(routeInformation.uri.toString());
    _deliverPendingDestination();
    return true;
  }

  void _deliverPendingDestination() {
    if (!mounted) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _deliverPendingDestination(),
      );
      return;
    }
    final destination = _pendingDestination;
    _pendingDestination = null;
    if (destination == null) return;
    if (destination == const SectionDestination(AppSection.catalog)) {
      navigator.popUntil((route) => route.isFirst);
    } else {
      navigator.pushNamedAndRemoveUntil(
        destination.routeName,
        (route) => route.isFirst,
      );
    }
  }

  Route<void> _createRoute(AppDestination destination) =>
      MaterialPageRoute<void>(
        settings: RouteSettings(name: destination.routeName),
        builder: (context) => switch (destination) {
          ProductDestination(:final productId) => BlocProvider(
            create: (context) => ProductDetailsCubit(
              analytics: widget.analytics,
              loadDetails: MockProductDetailsSource(
                productRepository: context.read<ProductRepository>(),
              ).getDetails,
            )..load(productId),
            child: ProductDetailsScreen(productId: productId),
          ),
          SectionDestination(section: AppSection.catalog) => BlocProvider(
            create: (context) => CatalogCubit(
              repository: context.read<ProductRepository>(),
              analytics: widget.analytics,
            )..loadInitial(),
            child: const CatalogScreen(),
          ),
          SectionDestination(section: AppSection.cart) => const CartScreen(),
          SectionDestination(section: AppSection.favorites) =>
            const FavoritesScreen(),
          SectionDestination(section: AppSection.notifications) =>
            NotificationsScreen(
              notifications: demoNotifications,
              analytics: widget.analytics,
            ),
          SectionDestination() => const AccountScreen(),
          InvalidDestination() => const InvalidLinkScreen(),
        },
      );

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<ProductRepository>(
      create: (_) => widget.productRepository ?? MockProductRepository(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CartCubit>(
            lazy: false,
            create: (context) => CartCubit(
              analytics: widget.analytics,
              cartRepository:
                  widget.cartRepository ??
                  SharedPreferencesCartRepository(
                    productRepository: context.read<ProductRepository>(),
                  ),
              productRepository: context.read<ProductRepository>(),
            )..restore(),
          ),
          BlocProvider<AuthCubit>(
            lazy: false,
            create: (_) => AuthCubit(
              analytics: widget.analytics,
              repository:
                  widget.authRepository ?? SharedPreferencesAuthRepository(),
            )..restore(),
          ),
          BlocProvider<FavoritesCubit>(
            lazy: false,
            create: (context) => FavoritesCubit(
              analytics: widget.analytics,
              favoritesRepository:
                  widget.favoritesRepository ??
                  SharedPreferencesFavoritesRepository(
                    productRepository: context.read<ProductRepository>(),
                  ),
              productRepository: context.read<ProductRepository>(),
            )..restore(),
          ),
        ],
        child: MaterialApp(
          navigatorKey: _navigatorKey,
          builder: (context, child) => AuthAppShell(
            onAccountPressed: _openAccount,
            cartAction: CartBadgeButton(onPressed: _openCart),
            onNotificationsPressed: () =>
                _navigatorKey.currentState?.pushNamed('/notifications'),
            child: child ?? const SizedBox.shrink(),
          ),
          title: 'ShopFlow',
          theme: ThemeData(
            // This is the theme of your application.
            //
            // TRY THIS: Try running your application with "flutter run". You'll see
            // the application has a purple toolbar. Then, without quitting the app,
            // try changing the seedColor in the colorScheme below to Colors.green
            // and then invoke "hot reload" (save your changes or press the "hot
            // reload" button in a Flutter-supported IDE, or press "r" if you used
            // the command line to start the app).
            //
            // Notice that the counter didn't reset back to zero; the application
            // state is not lost during the reload. To reset the state, use hot
            // restart instead.
            //
            // This works for code too, not just values: Most code changes can be
            // tested with just a hot reload.
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          ),
          onGenerateInitialRoutes: (initialRoute) {
            final destination = parseAppLink(initialRoute);
            return [
              _createRoute(const SectionDestination(AppSection.catalog)),
              if (destination != const SectionDestination(AppSection.catalog))
                _createRoute(destination),
            ];
          },
          onGenerateRoute: (settings) =>
              _createRoute(parseAppLink(settings.name ?? '')),
        ),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.
        child: Column(
          // Column is also a layout widget. It takes a list of children and
          // arranges them vertically. By default, it sizes itself to fit its
          // children horizontally, and tries to be as tall as its parent.
          //
          // Column has various properties to control how it sizes itself and
          // how it positions its children. Here we use mainAxisAlignment to
          // center the children vertically; the main axis here is the vertical
          // axis because Columns are vertical (the cross axis would be
          // horizontal).
          //
          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
          // action in the IDE, or press "p" in the console), to see the
          // wireframe for each widget.
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}
