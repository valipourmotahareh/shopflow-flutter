# نیازمندی‌ها و وضعیت پیاده‌سازی

مرجع: صورت‌مسئله Flutter Developer Technical Assignment (۷ صفحه). وضعیت جدول بر اساس سورس و تست‌های خودکار است، نه پذیرش دستگاه واقعی.

| نیازمندی | پیاده‌سازی اصلی | شواهد خودکار | وضعیت |
|---|---|---|---|
| FR-01 کاتالوگ بیش از ۱۰٬۰۰۰ کالا، صفحه‌ی ۲۰تایی و پیمایش | `mock_product_generator.dart`, `mock_product_repository.dart`, `catalog_cubit.dart` | `mock_product_repository_test.dart`, `catalog_cubit_test.dart`, `app_experience_test.dart` | PASS در داده و Pagination؛ پیمایش نهایی روی گوشی نیازمند پذیرش دستی |
| FR-02 جست‌وجو، فیلتر ترکیبی، مرتب‌سازی و Reset | Repository و `catalog_filter_sheet.dart` | `product_query_test.dart`, `catalog_filters_test.dart`, `product_matching_count_test.dart` | PASS در تست‌های خودکار |
| FR-03 جزئیات و گالری تصاویر | `mock_product_details_source.dart`, `product_gallery.dart` | `product_details_cubit_test.dart`, `product_gallery_assets_test.dart`, `benchmark_product_images_test.dart` | PASS برای viewer و benchmarkهای ۱۰۰/۲۰۰/۳۰۰ تصویر؛ گالری واقعی کالاها ۲–۹ عکس دارد؛ peak memory دستگاه هنوز اندازه‌گیری نشده |
| FR-04 علاقه‌مندی‌ها و ماندگاری | Favorites Repository/Cubit با namespace کاربر | تست‌های repository، ownership، state و UI در `test/features/favorites` | PASS در تست خودکار؛ restart روی گوشی در پذیرش دستی |
| FR-05 سبد خرید، مبلغ و محدودیت موجودی | `cart.dart`, `cart_cubit.dart`, SharedPreferences Repository | تست‌های entity، repository، cubit و UI در `test/features/cart` | PASS در تست خودکار |
| FR-06 ورود/خروج، اطلاعات کاربر و حفظ نشست | `auth_cubit.dart`, `shared_preferences_auth_repository.dart` | تست‌های account و `app_experience_test.dart` | PASS برای حساب نمایشی؛ سناریوی restart دستگاه در پذیرش دستی |
| FR-07 اعلان‌های محصول/عمومی/حساب و Inbox | Notifications Source/Repository/Cubit، adapter محلی Android/iOS | تست‌های repository، Cubit، adapter و routing در `test/features/notifications` | PASS برای جریان محلی آزمایشی؛ مجوز، tray و tapهای Native باید روی هر پلتفرم پذیرش شوند؛ Push سرور در Scope نیست |
| FR-08 Deep Link به بخش‌ها و محصول | `app_link_parser.dart`, `AppDestination`, Android manifest و iOS URL scheme | `app_link_parser_test.dart`, routing در `app_experience_test.dart` | PASS برای parser و مقصدهای پشتیبانی‌شده؛ Cold/Warm Start Native روی دستگاه هنوز بررسی نشده |
| FR-09 Firebase Analytics و Crashlytics | `firebase_telemetry.dart`, `error_reporting.dart` | `firebase_adapters_test.dart`, `event_dispatch_test.dart`, `telemetry_test.dart` | PASS برای مسیر کد و adapterها؛ ارسال به Console به‌علت نبود Credential واقعی BLOCKED |
| FR-10 داده و سرویس آزمایشی درون پروژه | تولید قطعی ۱۰٬۰۲۰ کالا، assets محلی، حساب نمایشی و Mock Notification Source | تست‌های کاتالوگ، assets، account، persistence و notifications | PASS برای اجرای بدون Backend/API محصول؛ مجوز تصاویر طبق مستندات مالک‌ارائه‌شده و محدود به تکلیف است |

## معیارهای کیفیت و محدوده

- پیمایش طولانی بدون تکرار یا جاافتادگی، فیلتر ترکیبی صحیح و جلوگیری از پاسخ قدیمی.
- ارائه تمام metadata تصاویر محصول و Decode در زمان نیاز؛ آزمون گالری ۱۰۰/۲۰۰/۳۰۰ با سنجش فریم و حافظه روی دستگاه واقعی.
- ماندگاری سبد، علاقه‌مندی و نشست پس از restart؛ سقف موجودی و جمع قیمت دقیق.
- مدیریت loading/empty/error/retry، لینک نامعتبر، مجوز اعلان و داده نامعتبر.
- RTL، اندازه متن و نمایشگرهای مختلف؛ رفتار قابل پیش‌بینی Back و ناوبری.
- سورس Android/iOS، داده محلی، README، تصمیم‌های مهندسی، گزارش تست و APK از commit تحویلی.

Backend، پرداخت، سفارش، Push سرور و اعتبارنامه واقعی Firebase در محدوده این دمو نیستند؛ Push و HTTPS App Links به‌عنوان قابلیت پیاده‌شده ادعا نمی‌شوند. تسک حد کمی FPS، زمان پاسخ یا حافظه تعیین نکرده است. معیارهای پذیرش دستی در [TEST_REPORT.md](TEST_REPORT.md) آمده‌اند.
