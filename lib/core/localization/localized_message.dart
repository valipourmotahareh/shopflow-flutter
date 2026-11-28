import '../errors/app_message_code.dart';
import '../../l10n/app_localizations.dart';

String localizeMessage(
  AppLocalizations l10n,
  AppMessageCode code,
) => switch (code) {
  AppMessageCode.appProductNotFound => l10n.appProductNotFound,
  AppMessageCode.accountSessionSaveFailed => l10n.accountSessionSaveFailed,
  AppMessageCode.accountLogoutSaveFailed => l10n.accountLogoutSaveFailed,
  AppMessageCode.accountSessionRestoreFailed =>
    l10n.accountSessionRestoreFailed,
  AppMessageCode.accountEmailRequired => l10n.accountEmailRequired,
  AppMessageCode.accountEmailInvalid => l10n.accountEmailInvalid,
  AppMessageCode.accountPasswordRequired => l10n.accountPasswordRequired,
  AppMessageCode.accountInvalidCredentials => l10n.accountInvalidCredentials,
  AppMessageCode.cartRestoreFailed => l10n.cartRestoreFailed,
  AppMessageCode.cartOperationFailed => l10n.cartOperationFailed,
  AppMessageCode.cartNotInCart => l10n.cartNotInCart,
  AppMessageCode.cartOutOfStock => l10n.cartOutOfStock,
  AppMessageCode.cartQuantityExceedsStock => l10n.cartQuantityExceedsStock,
  AppMessageCode.catalogLoadFailed => l10n.catalogLoadFailed,
  AppMessageCode.catalogLoadMoreFailed => l10n.catalogLoadMoreFailed,
  AppMessageCode.catalogDetailsFailed => l10n.catalogDetailsFailed,
  AppMessageCode.favoritesRestoreFailed => l10n.favoritesRestoreFailed,
  AppMessageCode.favoritesSignInRequired => l10n.favoritesSignInRequired,
  AppMessageCode.favoritesSaveFailed => l10n.favoritesSaveFailed,
  AppMessageCode.favoritesProductLoadFailed => l10n.favoritesProductLoadFailed,
  AppMessageCode.notificationPlatformUnavailable =>
    l10n.notificationPlatformUnavailable,
  AppMessageCode.notificationRestoreFailed => l10n.notificationRestoreFailed,
  AppMessageCode.notificationCleanupFailed => l10n.notificationCleanupFailed,
  AppMessageCode.notificationPermissionUnavailable =>
    l10n.notificationPermissionUnavailable,
  AppMessageCode.notificationAccountRequired =>
    l10n.notificationAccountRequired,
  AppMessageCode.notificationSaveFailed => l10n.notificationSaveFailed,
  AppMessageCode.notificationSavedWithoutPermission =>
    l10n.notificationSavedWithoutPermission,
  AppMessageCode.notificationSavedAndRequested =>
    l10n.notificationSavedAndRequested,
  AppMessageCode.notificationDisplayFailed => l10n.notificationDisplayFailed,
  AppMessageCode.notificationReadFailed => l10n.notificationReadFailed,
  AppMessageCode.notificationWrongOwner => l10n.notificationWrongOwner,
  AppMessageCode.notificationOpenFailed => l10n.notificationOpenFailed,
};
