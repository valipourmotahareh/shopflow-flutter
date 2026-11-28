import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @appCatalogTitle.
  ///
  /// In fa, this message translates to:
  /// **'محصولات'**
  String get appCatalogTitle;

  /// No description provided for @appStoreTitle.
  ///
  /// In fa, this message translates to:
  /// **'فروشگاه'**
  String get appStoreTitle;

  /// No description provided for @appCartTitle.
  ///
  /// In fa, this message translates to:
  /// **'سبد خرید'**
  String get appCartTitle;

  /// No description provided for @appFavoritesTitle.
  ///
  /// In fa, this message translates to:
  /// **'علاقه‌مندی‌ها'**
  String get appFavoritesTitle;

  /// No description provided for @appAccountTitle.
  ///
  /// In fa, this message translates to:
  /// **'حساب کاربری'**
  String get appAccountTitle;

  /// No description provided for @appRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get appRetry;

  /// No description provided for @appProductNotFound.
  ///
  /// In fa, this message translates to:
  /// **'محصول پیدا نشد.'**
  String get appProductNotFound;

  /// No description provided for @appUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'ناموجود'**
  String get appUnavailable;

  /// No description provided for @appInvalidLinkTitle.
  ///
  /// In fa, this message translates to:
  /// **'لینک نامعتبر'**
  String get appInvalidLinkTitle;

  /// No description provided for @appInvalidLinkMessage.
  ///
  /// In fa, this message translates to:
  /// **'این لینک معتبر نیست یا پشتیبانی نمی‌شود.'**
  String get appInvalidLinkMessage;

  /// No description provided for @appBackToProducts.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به محصولات'**
  String get appBackToProducts;

  /// No description provided for @appImageUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'تصویر محصول در دسترس نیست'**
  String get appImageUnavailable;

  /// No description provided for @accountRestoreSession.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی نشست'**
  String get accountRestoreSession;

  /// No description provided for @accountRestoringSessionLabel.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی نشست آزمایشی'**
  String get accountRestoringSessionLabel;

  /// No description provided for @accountRestoringSession.
  ///
  /// In fa, this message translates to:
  /// **'در حال بازیابی نشست آزمایشی…'**
  String get accountRestoringSession;

  /// No description provided for @accountLoginTitle.
  ///
  /// In fa, this message translates to:
  /// **'ورود آزمایشی'**
  String get accountLoginTitle;

  /// No description provided for @accountDemoAccountTitle.
  ///
  /// In fa, this message translates to:
  /// **'حساب نمایشی ShopFlow'**
  String get accountDemoAccountTitle;

  /// No description provided for @accountDemoAccountDescription.
  ///
  /// In fa, this message translates to:
  /// **'این حساب ساختگی است و ورود به‌صورت آفلاین انجام می‌شود.'**
  String get accountDemoAccountDescription;

  /// No description provided for @accountUseDemoAccount.
  ///
  /// In fa, this message translates to:
  /// **'استفاده از حساب نمایشی'**
  String get accountUseDemoAccount;

  /// No description provided for @accountEmail.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get accountEmail;

  /// No description provided for @accountPassword.
  ///
  /// In fa, this message translates to:
  /// **'رمز عبور'**
  String get accountPassword;

  /// No description provided for @accountTogglePassword.
  ///
  /// In fa, this message translates to:
  /// **'نمایش یا پنهان کردن رمز'**
  String get accountTogglePassword;

  /// No description provided for @accountSigningIn.
  ///
  /// In fa, this message translates to:
  /// **'در حال ورود…'**
  String get accountSigningIn;

  /// No description provided for @accountSignIn.
  ///
  /// In fa, this message translates to:
  /// **'ورود'**
  String get accountSignIn;

  /// No description provided for @accountProfileTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل آزمایشی'**
  String get accountProfileTitle;

  /// No description provided for @accountDemoProfileDescription.
  ///
  /// In fa, this message translates to:
  /// **'این پروفایل ساختگی و مخصوص نمایش آفلاین برنامه است.'**
  String get accountDemoProfileDescription;

  /// No description provided for @accountSigningOut.
  ///
  /// In fa, this message translates to:
  /// **'در حال خروج…'**
  String get accountSigningOut;

  /// No description provided for @accountSignOut.
  ///
  /// In fa, this message translates to:
  /// **'خروج از حساب'**
  String get accountSignOut;

  /// No description provided for @accountSignInToAccount.
  ///
  /// In fa, this message translates to:
  /// **'ورود به حساب'**
  String get accountSignInToAccount;

  /// No description provided for @accountSessionSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیرهٔ نشست انجام نشد. دوباره تلاش کنید.'**
  String get accountSessionSaveFailed;

  /// No description provided for @accountLogoutSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'خروج از حساب ذخیره نشد. دوباره تلاش کنید.'**
  String get accountLogoutSaveFailed;

  /// No description provided for @accountSessionRestoreFailed.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی نشست آزمایشی انجام نشد. دوباره تلاش کنید.'**
  String get accountSessionRestoreFailed;

  /// No description provided for @accountEmailRequired.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل را وارد کنید.'**
  String get accountEmailRequired;

  /// No description provided for @accountEmailInvalid.
  ///
  /// In fa, this message translates to:
  /// **'یک ایمیل معتبر وارد کنید.'**
  String get accountEmailInvalid;

  /// No description provided for @accountPasswordRequired.
  ///
  /// In fa, this message translates to:
  /// **'رمز عبور را وارد کنید.'**
  String get accountPasswordRequired;

  /// No description provided for @accountInvalidCredentials.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل یا رمز عبور آزمایشی نادرست است.'**
  String get accountInvalidCredentials;

  /// No description provided for @cartRestore.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی سبد خرید'**
  String get cartRestore;

  /// No description provided for @cartSaving.
  ///
  /// In fa, this message translates to:
  /// **'در حال ذخیرهٔ سبد خرید'**
  String get cartSaving;

  /// No description provided for @cartRestoreHint.
  ///
  /// In fa, this message translates to:
  /// **'برای بررسی آخرین وضعیت ذخیره‌شده، سبد را بازیابی کنید.'**
  String get cartRestoreHint;

  /// No description provided for @cartEmpty.
  ///
  /// In fa, this message translates to:
  /// **'سبد خرید شما خالی است.'**
  String get cartEmpty;

  /// No description provided for @cartRestoreShort.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی سبد'**
  String get cartRestoreShort;

  /// No description provided for @cartCannotAdd.
  ///
  /// In fa, this message translates to:
  /// **'افزودن ممکن نیست'**
  String get cartCannotAdd;

  /// No description provided for @cartStockLimit.
  ///
  /// In fa, this message translates to:
  /// **'سقف موجودی'**
  String get cartStockLimit;

  /// No description provided for @cartAdd.
  ///
  /// In fa, this message translates to:
  /// **'افزودن'**
  String get cartAdd;

  /// No description provided for @cartAddToCart.
  ///
  /// In fa, this message translates to:
  /// **'افزودن به سبد'**
  String get cartAddToCart;

  /// No description provided for @cartRestoreFailed.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی سبد خرید انجام نشد. دوباره تلاش کنید.'**
  String get cartRestoreFailed;

  /// No description provided for @cartOperationFailed.
  ///
  /// In fa, this message translates to:
  /// **'انجام عملیات سبد خرید ممکن نشد. دوباره تلاش کنید.'**
  String get cartOperationFailed;

  /// No description provided for @cartRemove.
  ///
  /// In fa, this message translates to:
  /// **'حذف'**
  String get cartRemove;

  /// No description provided for @cartNotInCart.
  ///
  /// In fa, this message translates to:
  /// **'محصول در سبد خرید نیست.'**
  String get cartNotInCart;

  /// No description provided for @cartOutOfStock.
  ///
  /// In fa, this message translates to:
  /// **'این محصول موجود نیست.'**
  String get cartOutOfStock;

  /// No description provided for @cartQuantityExceedsStock.
  ///
  /// In fa, this message translates to:
  /// **'تعداد درخواستی بیشتر از موجودی محصول است.'**
  String get cartQuantityExceedsStock;

  /// No description provided for @catalogResultsUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'نتایج در دسترس نیست'**
  String get catalogResultsUnavailable;

  /// No description provided for @catalogLoadingResults.
  ///
  /// In fa, this message translates to:
  /// **'در حال دریافت نتایج…'**
  String get catalogLoadingResults;

  /// No description provided for @catalogLoadMore.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری محصولات بیشتر'**
  String get catalogLoadMore;

  /// No description provided for @catalogRetryMore.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره برای محصولات بیشتر'**
  String get catalogRetryMore;

  /// No description provided for @catalogAllLoaded.
  ///
  /// In fa, this message translates to:
  /// **'همهٔ محصولات نمایش داده شد.'**
  String get catalogAllLoaded;

  /// No description provided for @catalogLoadingProducts.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری محصولات'**
  String get catalogLoadingProducts;

  /// No description provided for @catalogEmpty.
  ///
  /// In fa, this message translates to:
  /// **'محصولی پیدا نشد.'**
  String get catalogEmpty;

  /// No description provided for @catalogPriceAscending.
  ///
  /// In fa, this message translates to:
  /// **'ارزان‌ترین'**
  String get catalogPriceAscending;

  /// No description provided for @catalogPriceDescending.
  ///
  /// In fa, this message translates to:
  /// **'گران‌ترین'**
  String get catalogPriceDescending;

  /// No description provided for @catalogNewestFirst.
  ///
  /// In fa, this message translates to:
  /// **'جدیدترین'**
  String get catalogNewestFirst;

  /// No description provided for @catalogOldestFirst.
  ///
  /// In fa, this message translates to:
  /// **'قدیمی‌ترین'**
  String get catalogOldestFirst;

  /// No description provided for @catalogSearch.
  ///
  /// In fa, this message translates to:
  /// **'جست‌وجوی نام محصول'**
  String get catalogSearch;

  /// No description provided for @catalogClearSearch.
  ///
  /// In fa, this message translates to:
  /// **'پاک کردن جست‌وجو'**
  String get catalogClearSearch;

  /// No description provided for @catalogFilterButton.
  ///
  /// In fa, this message translates to:
  /// **'فیلتر و ترتیب'**
  String get catalogFilterButton;

  /// No description provided for @catalogClearFilters.
  ///
  /// In fa, this message translates to:
  /// **'حذف همه'**
  String get catalogClearFilters;

  /// No description provided for @catalogFilterTitle.
  ///
  /// In fa, this message translates to:
  /// **'فیلتر و مرتب‌سازی'**
  String get catalogFilterTitle;

  /// No description provided for @catalogCategory.
  ///
  /// In fa, this message translates to:
  /// **'دسته‌بندی'**
  String get catalogCategory;

  /// No description provided for @catalogAllCategories.
  ///
  /// In fa, this message translates to:
  /// **'همهٔ دسته‌ها'**
  String get catalogAllCategories;

  /// No description provided for @catalogMinPrice.
  ///
  /// In fa, this message translates to:
  /// **'حداقل قیمت (تومان)'**
  String get catalogMinPrice;

  /// No description provided for @catalogMaxPrice.
  ///
  /// In fa, this message translates to:
  /// **'حداکثر قیمت (تومان)'**
  String get catalogMaxPrice;

  /// No description provided for @catalogInvalidRange.
  ///
  /// In fa, this message translates to:
  /// **'حداکثر قیمت نباید کمتر از حداقل باشد.'**
  String get catalogInvalidRange;

  /// No description provided for @catalogSort.
  ///
  /// In fa, this message translates to:
  /// **'مرتب‌سازی'**
  String get catalogSort;

  /// No description provided for @catalogApplyFilters.
  ///
  /// In fa, this message translates to:
  /// **'اعمال فیلترها'**
  String get catalogApplyFilters;

  /// No description provided for @catalogInvalidPrice.
  ///
  /// In fa, this message translates to:
  /// **'مبلغ نامنفی معتبر با حداکثر یک رقم اعشار وارد کنید.'**
  String get catalogInvalidPrice;

  /// No description provided for @catalogDetailsTitle.
  ///
  /// In fa, this message translates to:
  /// **'جزئیات محصول'**
  String get catalogDetailsTitle;

  /// No description provided for @catalogLoadingDetails.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری جزئیات محصول'**
  String get catalogLoadingDetails;

  /// No description provided for @catalogDescription.
  ///
  /// In fa, this message translates to:
  /// **'توضیحات'**
  String get catalogDescription;

  /// No description provided for @catalogSpecifications.
  ///
  /// In fa, this message translates to:
  /// **'مشخصات'**
  String get catalogSpecifications;

  /// No description provided for @catalogCloseGallery.
  ///
  /// In fa, this message translates to:
  /// **'بستن گالری'**
  String get catalogCloseGallery;

  /// No description provided for @catalogResetZoom.
  ///
  /// In fa, this message translates to:
  /// **'بازنشانی بزرگ‌نمایی'**
  String get catalogResetZoom;

  /// No description provided for @catalogAvailable.
  ///
  /// In fa, this message translates to:
  /// **'موجود'**
  String get catalogAvailable;

  /// No description provided for @catalogEmptyGallery.
  ///
  /// In fa, this message translates to:
  /// **'تصویری در دسترس نیست.'**
  String get catalogEmptyGallery;

  /// No description provided for @catalogFullscreen.
  ///
  /// In fa, this message translates to:
  /// **'نمایش تمام‌صفحه'**
  String get catalogFullscreen;

  /// No description provided for @catalogLoadFailed.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری محصولات انجام نشد. دوباره تلاش کنید.'**
  String get catalogLoadFailed;

  /// No description provided for @catalogLoadMoreFailed.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری محصولات بیشتر انجام نشد. دوباره تلاش کنید.'**
  String get catalogLoadMoreFailed;

  /// No description provided for @catalogDetailsFailed.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری جزئیات محصول انجام نشد. دوباره تلاش کنید.'**
  String get catalogDetailsFailed;

  /// No description provided for @favoritesPersonalFavorites.
  ///
  /// In fa, this message translates to:
  /// **'علاقه‌مندی‌های شخصی شما'**
  String get favoritesPersonalFavorites;

  /// No description provided for @favoritesSignInHint.
  ///
  /// In fa, this message translates to:
  /// **'برای ذخیره و مشاهدهٔ علاقه‌مندی‌ها وارد حساب شوید.'**
  String get favoritesSignInHint;

  /// No description provided for @favoritesRestore.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی علاقه‌مندی‌ها'**
  String get favoritesRestore;

  /// No description provided for @favoritesUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'علاقه‌مندی‌ها قابل بازیابی نیستند.'**
  String get favoritesUnavailable;

  /// No description provided for @favoritesEmpty.
  ///
  /// In fa, this message translates to:
  /// **'هنوز علاقه‌مندی‌ای ندارید.'**
  String get favoritesEmpty;

  /// No description provided for @favoritesRestoreFailed.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.'**
  String get favoritesRestoreFailed;

  /// No description provided for @favoritesSignInRequired.
  ///
  /// In fa, this message translates to:
  /// **'برای علاقه‌مندی‌ها وارد حساب شوید.'**
  String get favoritesSignInRequired;

  /// No description provided for @favoritesSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیرهٔ علاقه‌مندی‌ها انجام نشد. دوباره تلاش کنید.'**
  String get favoritesSaveFailed;

  /// No description provided for @favoritesProductLoadFailed.
  ///
  /// In fa, this message translates to:
  /// **'دریافت اطلاعات محصول انجام نشد. دوباره تلاش کنید.'**
  String get favoritesProductLoadFailed;

  /// No description provided for @favoritesRestoring.
  ///
  /// In fa, this message translates to:
  /// **'در حال بازیابی علاقه‌مندی‌ها'**
  String get favoritesRestoring;

  /// No description provided for @favoritesRemove.
  ///
  /// In fa, this message translates to:
  /// **'حذف از علاقه‌مندی‌ها'**
  String get favoritesRemove;

  /// No description provided for @favoritesAdd.
  ///
  /// In fa, this message translates to:
  /// **'افزودن به علاقه‌مندی‌ها'**
  String get favoritesAdd;

  /// No description provided for @notificationWrongOwner.
  ///
  /// In fa, this message translates to:
  /// **'این اعلان در حساب فعلی در دسترس نیست.'**
  String get notificationWrongOwner;

  /// No description provided for @notificationOpenFailed.
  ///
  /// In fa, this message translates to:
  /// **'اعلان در دسترس نیست یا ثبت خواندن آن انجام نشد.'**
  String get notificationOpenFailed;

  /// No description provided for @notificationPlatformUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'اعلان دستگاه در دسترس نیست؛ صندوق داخل برنامه فعال می‌ماند.'**
  String get notificationPlatformUnavailable;

  /// No description provided for @notificationRestoreFailed.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی اعلان‌ها انجام نشد. دوباره تلاش کنید.'**
  String get notificationRestoreFailed;

  /// No description provided for @notificationCleanupFailed.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌سازی اعلان دستگاه انجام نشد. متن اعلان حساب در دستگاه عمومی و محافظت‌شده است.'**
  String get notificationCleanupFailed;

  /// No description provided for @notificationPermissionUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'مجوز یا نمایش اعلان دستگاه در دسترس نیست.'**
  String get notificationPermissionUnavailable;

  /// No description provided for @notificationAccountRequired.
  ///
  /// In fa, this message translates to:
  /// **'برای اعلان حساب ابتدا وارد حساب شوید.'**
  String get notificationAccountRequired;

  /// No description provided for @notificationSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیرهٔ اعلان انجام نشد؛ دریافت موفق گزارش نشد. دوباره تلاش کنید.'**
  String get notificationSaveFailed;

  /// No description provided for @notificationSavedWithoutPermission.
  ///
  /// In fa, this message translates to:
  /// **'اعلان در صندوق ذخیره شد؛ مجوز اعلان دستگاه داده نشده است.'**
  String get notificationSavedWithoutPermission;

  /// No description provided for @notificationSavedAndRequested.
  ///
  /// In fa, this message translates to:
  /// **'اعلان ذخیره شد و درخواست نمایش در دستگاه ارسال شد.'**
  String get notificationSavedAndRequested;

  /// No description provided for @notificationDisplayFailed.
  ///
  /// In fa, this message translates to:
  /// **'اعلان ذخیره شد؛ نمایش دستگاه ناموفق بود.'**
  String get notificationDisplayFailed;

  /// No description provided for @notificationReadFailed.
  ///
  /// In fa, this message translates to:
  /// **'ثبت خواندن اعلان انجام نشد. دوباره تلاش کنید.'**
  String get notificationReadFailed;

  /// No description provided for @notificationInboxTitle.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌های نمایشی'**
  String get notificationInboxTitle;

  /// No description provided for @notificationDemoControls.
  ///
  /// In fa, this message translates to:
  /// **'ابزار اعلان نمایشی'**
  String get notificationDemoControls;

  /// No description provided for @notificationRestoring.
  ///
  /// In fa, this message translates to:
  /// **'بازیابی اعلان‌ها'**
  String get notificationRestoring;

  /// No description provided for @notificationPermissionHint.
  ///
  /// In fa, this message translates to:
  /// **'مجوز اعلان دستگاه داده نشده؛ تاریخچه و دریافت داخل برنامه فعال است.'**
  String get notificationPermissionHint;

  /// No description provided for @notificationEmpty.
  ///
  /// In fa, this message translates to:
  /// **'اعلانی برای نمایش وجود ندارد.'**
  String get notificationEmpty;

  /// No description provided for @notificationRead.
  ///
  /// In fa, this message translates to:
  /// **'خوانده‌شده'**
  String get notificationRead;

  /// No description provided for @notificationUnread.
  ///
  /// In fa, this message translates to:
  /// **'خوانده‌نشده'**
  String get notificationUnread;

  /// No description provided for @notificationDemoHint.
  ///
  /// In fa, this message translates to:
  /// **'هر دکمه یک دریافت محلی تازه ایجاد می‌کند؛ این ابزار push سرور نیست.'**
  String get notificationDemoHint;

  /// No description provided for @notificationSendProduct.
  ///
  /// In fa, this message translates to:
  /// **'ارسال اعلان محصول'**
  String get notificationSendProduct;

  /// No description provided for @notificationSendGeneral.
  ///
  /// In fa, this message translates to:
  /// **'ارسال اعلان عمومی'**
  String get notificationSendGeneral;

  /// No description provided for @notificationSendAccount.
  ///
  /// In fa, this message translates to:
  /// **'ارسال اعلان حساب'**
  String get notificationSendAccount;

  /// No description provided for @notificationAccountSignIn.
  ///
  /// In fa, this message translates to:
  /// **'برای اعلان حساب وارد شوید'**
  String get notificationAccountSignIn;

  /// No description provided for @notificationRequestPermission.
  ///
  /// In fa, this message translates to:
  /// **'درخواست مجوز اعلان دستگاه'**
  String get notificationRequestPermission;

  /// No description provided for @notificationInbox.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌ها'**
  String get notificationInbox;

  /// No description provided for @notificationProductChannelDescription.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌های نمایشی محصول'**
  String get notificationProductChannelDescription;

  /// No description provided for @notificationGeneralChannel.
  ///
  /// In fa, this message translates to:
  /// **'پیام‌های عمومی'**
  String get notificationGeneralChannel;

  /// No description provided for @notificationGeneralChannelDescription.
  ///
  /// In fa, this message translates to:
  /// **'پیام‌های عمومی نمایشی شاپ‌فلو'**
  String get notificationGeneralChannelDescription;

  /// No description provided for @notificationAccountChannelDescription.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌های خصوصی نمایشی حساب'**
  String get notificationAccountChannelDescription;

  /// No description provided for @notificationPrivateTitle.
  ///
  /// In fa, this message translates to:
  /// **'پیام حساب کاربری ShopFlow'**
  String get notificationPrivateTitle;

  /// No description provided for @notificationPrivateMessage.
  ///
  /// In fa, this message translates to:
  /// **'برای مشاهده، وارد حساب مرتبط شوید.'**
  String get notificationPrivateMessage;

  /// No description provided for @accountDemoCredentials.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل: {email}\nرمز عبور: {password}'**
  String accountDemoCredentials(String email, String password);

  /// No description provided for @accountProfileId.
  ///
  /// In fa, this message translates to:
  /// **'شناسهٔ آزمایشی: {id}'**
  String accountProfileId(String id);

  /// No description provided for @appCartCount.
  ///
  /// In fa, this message translates to:
  /// **'{count, plural, other{سبد خرید، {count} کالا}}'**
  String appCartCount(int count);

  /// No description provided for @cartTotalCount.
  ///
  /// In fa, this message translates to:
  /// **'تعداد کل: {count}'**
  String cartTotalCount(int count);

  /// No description provided for @cartTotalAmount.
  ///
  /// In fa, this message translates to:
  /// **'مبلغ کل: {amount}'**
  String cartTotalAmount(String amount);

  /// No description provided for @cartAddQuantity.
  ///
  /// In fa, this message translates to:
  /// **'افزودن ({quantity})'**
  String cartAddQuantity(int quantity);

  /// No description provided for @cartUnitPrice.
  ///
  /// In fa, this message translates to:
  /// **'قیمت واحد: {price}'**
  String cartUnitPrice(String price);

  /// No description provided for @cartIncrement.
  ///
  /// In fa, this message translates to:
  /// **'افزایش تعداد {productName}'**
  String cartIncrement(String productName);

  /// No description provided for @cartQuantity.
  ///
  /// In fa, this message translates to:
  /// **'تعداد: {count}'**
  String cartQuantity(int count);

  /// No description provided for @cartRemoveLast.
  ///
  /// In fa, this message translates to:
  /// **'حذف آخرین عدد {productName}'**
  String cartRemoveLast(String productName);

  /// No description provided for @cartDecrement.
  ///
  /// In fa, this message translates to:
  /// **'کاهش تعداد {productName}'**
  String cartDecrement(String productName);

  /// No description provided for @cartItemTotal.
  ///
  /// In fa, this message translates to:
  /// **'جمع این محصول: {amount}'**
  String cartItemTotal(String amount);

  /// No description provided for @catalogResultCount.
  ///
  /// In fa, this message translates to:
  /// **'{total} نتیجه · {loaded} نمایش داده شده'**
  String catalogResultCount(int total, int loaded);

  /// No description provided for @catalogSortLabel.
  ///
  /// In fa, this message translates to:
  /// **'مرتب‌سازی: {label}'**
  String catalogSortLabel(String label);

  /// No description provided for @catalogSearchLabel.
  ///
  /// In fa, this message translates to:
  /// **'جست‌وجو: {query}'**
  String catalogSearchLabel(String query);

  /// No description provided for @catalogMinimumLabel.
  ///
  /// In fa, this message translates to:
  /// **'از {amount}'**
  String catalogMinimumLabel(String amount);

  /// No description provided for @catalogMaximumLabel.
  ///
  /// In fa, this message translates to:
  /// **'تا {amount}'**
  String catalogMaximumLabel(String amount);

  /// No description provided for @catalogStock.
  ///
  /// In fa, this message translates to:
  /// **'موجودی: {quantity}'**
  String catalogStock(int quantity);

  /// No description provided for @catalogFullscreenLabel.
  ///
  /// In fa, this message translates to:
  /// **'نمایش تمام‌صفحه {label}'**
  String catalogFullscreenLabel(String label);

  /// No description provided for @catalogImagePosition.
  ///
  /// In fa, this message translates to:
  /// **'تصویر {position} از {total}'**
  String catalogImagePosition(int position, int total);

  /// No description provided for @catalogToman.
  ///
  /// In fa, this message translates to:
  /// **'{amount} تومان'**
  String catalogToman(String amount);

  /// No description provided for @notificationSummary.
  ///
  /// In fa, this message translates to:
  /// **'{total} اعلان · {unread} خوانده‌نشده'**
  String notificationSummary(int total, int unread);

  /// No description provided for @notificationUnreadCount.
  ///
  /// In fa, this message translates to:
  /// **'{count, plural, other{اعلان‌ها؛ {count} خوانده‌نشده}}'**
  String notificationUnreadCount(int count);

  /// No description provided for @notificationDemoProductTitle.
  ///
  /// In fa, this message translates to:
  /// **'یک محصول برای شما'**
  String get notificationDemoProductTitle;

  /// No description provided for @notificationDemoProductMessage.
  ///
  /// In fa, this message translates to:
  /// **'جزئیات و گالری خط چشم سرژه را در کاتالوگ نمایشی ببینید.'**
  String get notificationDemoProductMessage;

  /// No description provided for @notificationDemoAccountTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل آزمایشی شما'**
  String get notificationDemoAccountTitle;

  /// No description provided for @notificationDemoAccountMessage.
  ///
  /// In fa, this message translates to:
  /// **'برای مشاهدهٔ پروفایل، با حساب نمایشی ShopFlow وارد شوید.'**
  String get notificationDemoAccountMessage;

  /// No description provided for @notificationDemoGeneralTitle.
  ///
  /// In fa, this message translates to:
  /// **'به ShopFlow خوش آمدید'**
  String get notificationDemoGeneralTitle;

  /// No description provided for @notificationDemoGeneralMessage.
  ///
  /// In fa, this message translates to:
  /// **'محصولات آرایشی و بهداشتی کاتالوگ نمایشی را مرور کنید.'**
  String get notificationDemoGeneralMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
