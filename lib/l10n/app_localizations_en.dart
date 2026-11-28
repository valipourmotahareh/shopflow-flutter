// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appCatalogTitle => 'Products';

  @override
  String get appStoreTitle => 'Store';

  @override
  String get appCartTitle => 'Cart';

  @override
  String get appFavoritesTitle => 'Favorites';

  @override
  String get appAccountTitle => 'Account';

  @override
  String get appRetry => 'Try again';

  @override
  String get appProductNotFound => 'Product not found.';

  @override
  String get appUnavailable => 'Unavailable';

  @override
  String get appInvalidLinkTitle => 'Invalid link';

  @override
  String get appInvalidLinkMessage => 'This link is invalid or unsupported.';

  @override
  String get appBackToProducts => 'Back to products';

  @override
  String get appImageUnavailable => 'Product image unavailable';

  @override
  String get accountRestoreSession => 'Restore session';

  @override
  String get accountRestoringSessionLabel => 'Restoring demo session';

  @override
  String get accountRestoringSession => 'Restoring demo session…';

  @override
  String get accountLoginTitle => 'Demo sign in';

  @override
  String get accountDemoAccountTitle => 'ShopFlow demo account';

  @override
  String get accountDemoAccountDescription =>
      'This is a fictional account; sign in works offline.';

  @override
  String get accountUseDemoAccount => 'Use demo account';

  @override
  String get accountEmail => 'Email';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountTogglePassword => 'Show or hide password';

  @override
  String get accountSigningIn => 'Signing in…';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountProfileTitle => 'Demo profile';

  @override
  String get accountDemoProfileDescription =>
      'This profile is fictional and for the offline demo.';

  @override
  String get accountSigningOut => 'Signing out…';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignInToAccount => 'Sign in to your account';

  @override
  String get accountSessionSaveFailed =>
      'Could not save the session. Try again.';

  @override
  String get accountLogoutSaveFailed => 'Could not save sign out. Try again.';

  @override
  String get accountSessionRestoreFailed =>
      'Could not restore the demo session. Try again.';

  @override
  String get accountEmailRequired => 'Enter your email.';

  @override
  String get accountEmailInvalid => 'Enter a valid email.';

  @override
  String get accountPasswordRequired => 'Enter your password.';

  @override
  String get accountInvalidCredentials =>
      'The demo email or password is incorrect.';

  @override
  String get cartRestore => 'Restore cart';

  @override
  String get cartSaving => 'Saving cart';

  @override
  String get cartRestoreHint =>
      'Restore the cart to check its latest saved state.';

  @override
  String get cartEmpty => 'Your cart is empty.';

  @override
  String get cartRestoreShort => 'Restore cart';

  @override
  String get cartCannotAdd => 'Cannot add';

  @override
  String get cartStockLimit => 'Stock limit';

  @override
  String get cartAdd => 'Add';

  @override
  String get cartAddToCart => 'Add to cart';

  @override
  String get cartRestoreFailed => 'Could not restore the cart. Try again.';

  @override
  String get cartOperationFailed => 'Could not update the cart. Try again.';

  @override
  String get cartRemove => 'Remove';

  @override
  String get cartNotInCart => 'This product is not in the cart.';

  @override
  String get cartOutOfStock => 'This product is out of stock.';

  @override
  String get cartQuantityExceedsStock =>
      'The requested quantity exceeds available stock.';

  @override
  String get catalogResultsUnavailable => 'Results unavailable';

  @override
  String get catalogLoadingResults => 'Loading results…';

  @override
  String get catalogLoadMore => 'Load more products';

  @override
  String get catalogRetryMore => 'Retry loading more products';

  @override
  String get catalogAllLoaded => 'All products are shown.';

  @override
  String get catalogLoadingProducts => 'Loading products';

  @override
  String get catalogEmpty => 'No products found.';

  @override
  String get catalogPriceAscending => 'Lowest price';

  @override
  String get catalogPriceDescending => 'Highest price';

  @override
  String get catalogNewestFirst => 'Newest';

  @override
  String get catalogOldestFirst => 'Oldest';

  @override
  String get catalogSearch => 'Search product names';

  @override
  String get catalogClearSearch => 'Clear search';

  @override
  String get catalogFilterButton => 'Filter and sort';

  @override
  String get catalogClearFilters => 'Clear all';

  @override
  String get catalogFilterTitle => 'Filter and sort';

  @override
  String get catalogCategory => 'Category';

  @override
  String get catalogAllCategories => 'All categories';

  @override
  String get catalogMinPrice => 'Minimum price (toman)';

  @override
  String get catalogMaxPrice => 'Maximum price (toman)';

  @override
  String get catalogInvalidRange =>
      'Maximum price cannot be less than minimum price.';

  @override
  String get catalogSort => 'Sort by';

  @override
  String get catalogApplyFilters => 'Apply filters';

  @override
  String get catalogInvalidPrice =>
      'Enter a valid nonnegative amount with at most one decimal place.';

  @override
  String get catalogDetailsTitle => 'Product details';

  @override
  String get catalogLoadingDetails => 'Loading product details';

  @override
  String get catalogDescription => 'Description';

  @override
  String get catalogSpecifications => 'Specifications';

  @override
  String get catalogCloseGallery => 'Close gallery';

  @override
  String get catalogResetZoom => 'Reset zoom';

  @override
  String get catalogAvailable => 'Available';

  @override
  String get catalogEmptyGallery => 'No images available.';

  @override
  String get catalogFullscreen => 'View full screen';

  @override
  String get catalogLoadFailed => 'Could not load products. Try again.';

  @override
  String get catalogLoadMoreFailed =>
      'Could not load more products. Try again.';

  @override
  String get catalogDetailsFailed =>
      'Could not load product details. Try again.';

  @override
  String get favoritesPersonalFavorites => 'Your personal favorites';

  @override
  String get favoritesSignInHint => 'Sign in to save and view favorites.';

  @override
  String get favoritesRestore => 'Restore favorites';

  @override
  String get favoritesUnavailable => 'Favorites cannot be restored.';

  @override
  String get favoritesEmpty => 'You have no favorites yet.';

  @override
  String get favoritesRestoreFailed =>
      'Could not restore favorites. Try again.';

  @override
  String get favoritesSignInRequired => 'Sign in to use favorites.';

  @override
  String get favoritesSaveFailed => 'Could not save favorites. Try again.';

  @override
  String get favoritesProductLoadFailed =>
      'Could not load product details. Try again.';

  @override
  String get favoritesRestoring => 'Restoring favorites';

  @override
  String get favoritesRemove => 'Remove from favorites';

  @override
  String get favoritesAdd => 'Add to favorites';

  @override
  String get notificationWrongOwner =>
      'This notification is not available for the current account.';

  @override
  String get notificationOpenFailed =>
      'Notification unavailable or its read status could not be saved.';

  @override
  String get notificationPlatformUnavailable =>
      'Device notifications are unavailable; the in-app inbox still works.';

  @override
  String get notificationRestoreFailed =>
      'Could not restore notifications. Try again.';

  @override
  String get notificationCleanupFailed =>
      'Could not clear device notifications. Private account text remains protected.';

  @override
  String get notificationPermissionUnavailable =>
      'Device notification permission or display is unavailable.';

  @override
  String get notificationAccountRequired =>
      'Sign in before sending an account notification.';

  @override
  String get notificationSaveFailed =>
      'Could not save the notification; receipt was not recorded. Try again.';

  @override
  String get notificationSavedWithoutPermission =>
      'Saved to the inbox; device notification permission was not granted.';

  @override
  String get notificationSavedAndRequested =>
      'Saved and requested display on the device.';

  @override
  String get notificationDisplayFailed =>
      'Saved to the inbox; device display failed.';

  @override
  String get notificationReadFailed =>
      'Could not mark the notification as read. Try again.';

  @override
  String get notificationInboxTitle => 'Demo notifications';

  @override
  String get notificationDemoControls => 'Demo notification tools';

  @override
  String get notificationRestoring => 'Restoring notifications';

  @override
  String get notificationPermissionHint =>
      'Device notification permission was not granted; in-app history still works.';

  @override
  String get notificationEmpty => 'No notifications to display.';

  @override
  String get notificationRead => 'Read';

  @override
  String get notificationUnread => 'Unread';

  @override
  String get notificationDemoHint =>
      'Each button creates a local receipt; this is not server push.';

  @override
  String get notificationSendProduct => 'Send product notification';

  @override
  String get notificationSendGeneral => 'Send general notification';

  @override
  String get notificationSendAccount => 'Send account notification';

  @override
  String get notificationAccountSignIn => 'Sign in for account notifications';

  @override
  String get notificationRequestPermission =>
      'Request device notification permission';

  @override
  String get notificationInbox => 'Notifications';

  @override
  String get notificationProductChannelDescription =>
      'Demo product notifications';

  @override
  String get notificationGeneralChannel => 'General messages';

  @override
  String get notificationGeneralChannelDescription =>
      'ShopFlow demo general messages';

  @override
  String get notificationAccountChannelDescription =>
      'Private demo account notifications';

  @override
  String get notificationPrivateTitle => 'ShopFlow account message';

  @override
  String get notificationPrivateMessage =>
      'Sign in to the associated account to view it.';

  @override
  String accountDemoCredentials(String email, String password) {
    return 'Email: $email\nPassword: $password';
  }

  @override
  String accountProfileId(String id) {
    return 'Demo ID: $id';
  }

  @override
  String appCartCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cart, $count items',
      one: 'Cart, 1 item',
      zero: 'Cart, no items',
    );
    return '$_temp0';
  }

  @override
  String cartTotalCount(int count) {
    return 'Total items: $count';
  }

  @override
  String cartTotalAmount(String amount) {
    return 'Total: $amount';
  }

  @override
  String cartAddQuantity(int quantity) {
    return 'Add ($quantity)';
  }

  @override
  String cartUnitPrice(String price) {
    return 'Unit price: $price';
  }

  @override
  String cartIncrement(String productName) {
    return 'Increase quantity of $productName';
  }

  @override
  String cartQuantity(int count) {
    return 'Quantity: $count';
  }

  @override
  String cartRemoveLast(String productName) {
    return 'Remove the last $productName';
  }

  @override
  String cartDecrement(String productName) {
    return 'Decrease quantity of $productName';
  }

  @override
  String cartItemTotal(String amount) {
    return 'Item total: $amount';
  }

  @override
  String catalogResultCount(int total, int loaded) {
    return '$total results · $loaded shown';
  }

  @override
  String catalogSortLabel(String label) {
    return 'Sort: $label';
  }

  @override
  String catalogSearchLabel(String query) {
    return 'Search: $query';
  }

  @override
  String catalogMinimumLabel(String amount) {
    return 'From $amount';
  }

  @override
  String catalogMaximumLabel(String amount) {
    return 'To $amount';
  }

  @override
  String catalogStock(int quantity) {
    return 'In stock: $quantity';
  }

  @override
  String catalogFullscreenLabel(String label) {
    return 'View $label full screen';
  }

  @override
  String catalogImagePosition(int position, int total) {
    return 'Image $position of $total';
  }

  @override
  String catalogToman(String amount) {
    return '$amount toman';
  }

  @override
  String notificationSummary(int total, int unread) {
    return '$total notifications · $unread unread';
  }

  @override
  String notificationUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications; $count unread',
      one: 'Notifications; 1 unread',
      zero: 'Notifications; none unread',
    );
    return '$_temp0';
  }

  @override
  String get notificationDemoProductTitle => 'A product for you';

  @override
  String get notificationDemoProductMessage =>
      'Explore the Serje eyeliner details and gallery in the demo catalog.';

  @override
  String get notificationDemoAccountTitle => 'Your demo profile';

  @override
  String get notificationDemoAccountMessage =>
      'Sign in to the ShopFlow demo account to view your profile.';

  @override
  String get notificationDemoGeneralTitle => 'Welcome to ShopFlow';

  @override
  String get notificationDemoGeneralMessage =>
      'Browse beauty and personal care products in the demo catalog.';
}
