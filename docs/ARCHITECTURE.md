# معماری و تصمیم‌های مهندسی

## ساختار و مرزها

```text
lib/
  main.dart             # bootstrap + telemetry
  app/                  # application composition/navigation
  core/                 # DI, navigation, telemetry, theme
  features/             # account, cart, catalog, favorites, notifications
    .../domain/          # entities, contracts, business rules
    .../data/            # mock sources, repositories, persistence adapters
    .../presentation/    # Cubits, states, screens, widgets
```

معماری Feature-first با مرزهای عملی Clean Architecture انتخاب شده است؛ UI و Data به قرارداد Domain وابسته‌اند. تزریق پیاده‌سازی در composition root انجام می‌شود. Use Case یا abstraction مستقل فقط در صورت وجود مسئولیت واقعی لازم است. این رویکرد نسبت به Page-centric تست‌پذیرتر است و نسبت به لایه‌بندی برای هر عملیات، پیچیدگی کمتری دارد.

## وضعیت و تزریق وابستگی

- Cubit برای جریان‌های فرمان/وضعیت، stateهای immutable و Equatable برای مقایسه مقادیر. BlocSelector/buildWhen در نقاط مرتبط برای محدود کردن rebuild.
- `AppCompositionRoot` از `GetIt.asNewInstance()` استفاده می‌کند؛ instance مستقل برای هر اپ، constructor injection در Featureها، singleton/lazy singleton برای وابستگی مشترک و factory پارامتردار برای ProductDetailsCubit.
- AppCompositionRoot علاوه بر ثبت وابستگی‌ها، هماهنگ‌کننده‌های سطح برنامه را در همان container ثبت می‌کند. ShopFlowApp فقط نقطه ترکیب را می‌سازد، چرخه حیات آن را کنترل می‌کند و وابستگی‌های آماده را به UI می‌دهد. AppSession راه‌اندازی و binding حساب را مدیریت می‌کند و در dispose اشتراک حساب را لغو می‌کند؛ AppCompositionRoot مالک آزادسازی هماهنگ‌کننده‌ها و Cubitهای app-scoped است. Cubit جزئیات route-scoped است. AppRouter مالک Navigator اصلی، route history و انتخاب تب‌هاست؛ FavoriteAction و NotificationAction جریان‌های ورود و تعامل اختصاصی خود را هماهنگ می‌کنند. تست DI جداسازی instanceها و close را بررسی می‌کند.

## کاتالوگ و کارایی

`MockProductRepository` کاتالوگ قطعی ۱۰٬۰۲۰ محصول را یک‌بار تولید می‌کند. lookup شناسه با Map؛ فیلتر و sort روی مجموعه کامل با tie-breaker شناسه، سپس pagination بیست‌تایی. cache فقط آخرین معیار Query را بدون شماره صفحه نگه می‌دارد تا صفحات بعدی همان filter/sort را تکرار نکنند. تغییر معیار cache را جایگزین می‌کند. totalCount مستقل از تعداد loaded است.

CatalogCubit با query version پاسخ قدیمی را رد می‌کند؛ بارگذاری هم‌زمان صفحه بعد، صفحه تکراری و append به Query قبلی کنترل می‌شوند. خطای pagination داده قبلی را حفظ می‌کند. جست‌وجو debounce و Grid lazy دارد. هزینه اولین filter/sort همچنان روی main isolate است؛ بدون شواهد profiling، isolate یا دیتابیس اضافه نشده است.

## تصاویر و حافظه

تصاویر محلی WebP با سقف ضلع ۱۶۰۰ پیکسل، SHA-256 و dedup ذخیره شده‌اند؛ metadata کامل گالری از منبع جزئیات می‌آید، نه همه bitmapها. PageView.builder و ResizeImage برای Decode متناسب، allowImplicitScrolling برای آماده‌سازی محدود صفحات مجاور و Cache Key پایه یکسان در دو نمایش استفاده می‌شوند. هیچ Precache صریح یا Cache Manager اختصاصی وجود ندارد. Zoom فقط در نمایشگر مستقل؛ پس از بزرگ‌نمایی معنادار یا Double Tap کیفیت تا سقف ۱۶۰۰ ارتقا می‌یابد و gaplessPlayback فریم همان تصویر را حفظ می‌کند. اندازه Decode پایه بر اساس عرض صفحه/DPR تا ۱۲۰۰ است و ممکن است برای گالری داخلی کمی بیش از نیاز باشد. ImageCache می‌تواند صفحات قبلی را نگه دارد؛ تعداد ویجت‌ها معادل سقف حافظه نیست. Thumbnail کاتالوگ تراکم Decode را به ۲ محدود می‌کند؛ گالری و سایر مصرف‌کنندگان همان رفتار قبلی را دارند. گزارش Profile دستگاه کاهش Jank را نشان داده است، ولی مقایسه کنترل‌شده و peak memory هنوز تأیید نشده‌اند.

## ذخیره‌سازی و مالکیت

Mock repository جایگزین Backend است؛ SQLite/Drift/Hive برای این داده ثابت و وضعیت کوچک کاربر ضروری نیستند. SharedPreferencesAsync برای cart/session/favorites/notifications استفاده می‌شود؛ غیرتراکنشی و نامناسب برای رمز یا secrets واقعی. مبلغ با عدد صحیح ریال، موجودی سقف quantity است.

Catalog/Details/Cart عمومی‌اند؛ Favorites و حساب نیازمند ورود. Favorites بر اساس شناسه کاربر جداست؛ logout داده ذخیره را حذف نمی‌کند و state فعال را پاک می‌کند. داده legacy بدون مالک خودکار واگذار نمی‌شود. Favorite مهمان فقط پس از login موفق به‌صورت idempotent ادامه می‌یابد؛ لغو یا شکست login بدون mutation. Cart متعلق به نصب دستگاه است و هنگام login/logout merge یا clear نمی‌شود. پاسخ قدیمی حساب نباید به state مالک جدید وارد شود.

## ناوبری و اعلان‌ها

یک Material Navigator با AppDestination و parser برای scheme shopflow؛ IndexedStack وضعیت چهار تب Catalog/Favorites/Cart/Account را حفظ می‌کند. Details و Inbox روی همان stack؛ بازگشت از Cart بازشده از Details به محصول. انتخاب Navigator موجود به جای افزودن router جدید، متناسب با اندازه پروژه است.

اعلان‌های محلی از سه template محصول/عمومی/حساب تولید می‌شوند؛ repository تاریخچه، unread و sequence را ذخیره می‌کند. SystemNotificationGateway وابستگی Native را از Domain جدا می‌کند. Payload فقط شناسه و hint مالک دارد؛ مقصد از رکورد مجاز resolve می‌شود. متن خصوصی حساب در tray نمایش داده نمی‌شود؛ logout اعلان خصوصی نامرتبط را لغو می‌کند. رد مجوز نمایش سیستم، تاریخچه داخلی را حذف نمی‌کند. اعلان تازه در حالت بسته بودن اپ یا Push سرور پیاده نشده؛ tap اعلان قبلی مسیر cold launch دارد که نیازمند تست Native است. SharedPreferences تضمین exactly-once بین storage، analytics و سیستم‌عامل نمی‌دهد؛ تاریخچه کوچک دمو سقف پاک‌سازی خودکار ندارد.

## مشاهده‌پذیری

Analytics و Crashlytics پشت adapterهای قابل تزریق‌اند؛ demo بدون Credential اجرا می‌شود. شکست telemetry عملیات کسب‌وکار را مختل نمی‌کند. رویداد search شمار کل نتایج پذیرفته‌شده را ارسال می‌کند، نه متن جست‌وجو. رویداد دریافت اعلان پس از ذخیره دریافت جدید و open پس از تعامل و ثبت موفق خواندن است. نام رزروشده notification_open در adapter Firebase به demo_notification_open تبدیل می‌شود. رویدادها best effort هستند؛ هیچ تضمین ارسال هنگام termination وجود ندارد. اطلاعات حساب، متن اعلان و رمز ارسال نمی‌شوند؛ stack خطا ممکن است داده حساس داشته باشد و باید از درج آن در exception اجتناب کرد.

## اعتبارسنجی و Trade-offها

تست‌های repository/entity/Cubit/widget و adapter، DI isolation، مالکیت و مرزهای داده را بررسی می‌کنند. CI از lockfile، format، analyzer، تست و APK محافظت می‌کند. این شواهد جای profiling دستگاه، iOS build یا اتصال واقعی Firebase نیستند. جزئیات در [TEST_REPORT.md](TEST_REPORT.md).
