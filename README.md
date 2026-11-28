# ShopFlow

اپلیکیشن Flutter آزمایشی برای مشاهده و مدیریت کاتالوگ کالا؛ پیاده‌سازی بر اساس صورت‌مسئله‌ی **Flutter Developer Technical Assignment** ایران هتل آنلاین.

## اجرا

نیازمندی‌های نسخه‌ای: Flutter **3.35.1**، Dart **3.9.x** و JDK **17**.

```bash
flutter pub get --enforce-lockfile
flutter run
```

برای ساخت نسخه‌ی Release اندروید:

```bash
flutter build apk --release --no-pub
```

برنامه برای داده‌ی کاتالوگ، محصولات، تصاویر و عملیات آزمایشی به Backend یا API محصول وابسته نیست.

## حساب نمایشی

- ایمیل: `demo@shopflow.example`
- رمز: `ShopFlowDemo123!`

ورود آفلاین است. رمز در Session ذخیره نمی‌شود.

## قابلیت‌ها

- ۱۰٬۰۲۰ محصول با صفحه‌بندی ۲۰تایی، بارگذاری پیوسته، جست‌وجو، فیلتر ترکیبی و مرتب‌سازی پایدار.
- جزئیات کالا، دسته‌بندی، قیمت، موجودی، مشخصات و گالری قابل پیمایش/بزرگ‌نمایی.
- سبد خرید و علاقه‌مندی‌های ماندگار؛ کنترل سقف موجودی و محاسبه‌ی مبلغ با عدد صحیح ریال.
- نشست آزمایشی ماندگار، صندوق اعلان و مسیرهای typed برای اعلان و Deep Link.
- رابط فارسی پیش‌فرض و منابع ترجمه انگلیسی با gen-l10n و پشتیبانی RTL/LTR؛ محتوای نمونه کالاها فارسی است.
- Adapterهای Firebase Analytics و Crashlytics که بدون Credential واقعی خاموش می‌مانند.

مستندات: [نیازمندی‌ها](docs/REQUIREMENTS.md)، [معماری و تصمیم‌ها](docs/ARCHITECTURE.md)، [گزارش تست](docs/TEST_REPORT.md).

## داده و تصاویر

کاتالوگ ۱۰٬۰۲۰ رکورد دارد: محصولات منتخب و داده‌ی ساختگی قطعی. تصاویر محلی WebP هستند و اجرای اصلی برنامه به شبکه نیاز ندارد. برای برخی کالاهای ساختگی، تصویر واقعی مرتبط با دسته به‌صورت مشترک استفاده می‌شود.

گالری محصولات واقعی منبع ۲ تا ۹ فایل دارد. سه کالای مصنوعی ویژه به‌ترتیب ۱۰۰، ۲۰۰ و ۳۰۰ فایل محلی متمایز را برای آزمون پیمایش، بزرگ‌نمایی و حافظه ارائه می‌کنند؛ این تصاویر متعلق به محصولات متفاوت‌اند و ادعای گالری ۱۰۰ تا ۳۰۰ عکس واقعی برای هر کالای برنددار نیستند. ۷۳۳ فایل WebP یکتا (۴۲٫۳۰ MiB)، حداکثر ضلع ۱۶۰۰، نام‌گذاری SHA-256 و حذف فایل تکراری. در Catalog عبارت «آزمون گالری» را جست‌وجو کنید. Manifest تصاویر در `tool/product_image_manifest.json` برای تست و ردگیری منبع حفظ شده است.

## اعلان‌ها

اعلان‌های محصول، عمومی و حساب از ابزار نمایشی در صندوق اعلان تولید می‌شوند و داخل برنامه ذخیره می‌شوند. این قابلیت **local notification** است؛ Push از سرور یا دریافت اعلان جدید هنگام بسته‌بودن برنامه پیاده‌سازی نشده است. برای آزمون اعلان سیستم‌عامل، در اپ روی صندوق اعلان بزنید، ابزار آزمایشی را باز کنید و مجوز را بدهید. مراحل کامل در [گزارش تست](docs/TEST_REPORT.md) آمده است.

## Deep Link

Scheme پشتیبانی‌شده: `shopflow://`. نمونه‌ها:

```text
shopflow://products/liateam-p01-01
shopflow://catalog
shopflow://favorites
shopflow://cart
shopflow://notifications
shopflow://account
shopflow://profile
```

لینک‌های HTTPS، query، fragment و مقصدهای ناشناخته پشتیبانی نمی‌شوند. پیکربندی Native در Android و iOS برای scheme موجود است.

## Firebase

اتصال Firebase به‌صورت پیش‌فرض غیرفعال است تا برنامه بدون فایل‌های محرمانه و پروژه‌ی Console اجرا شود. برای اتصال واقعی، اپ‌های Android/iOS را در Firebase ثبت کنید، `google-services.json` و `GoogleService-Info.plist` و تنظیمات native Google Services/Crashlytics را طبق [راهنمای FlutterFire](https://firebase.google.com/docs/flutter/setup) اضافه کنید؛ سپس با `--dart-define=FIREBASE_ENABLED=true` اجرا کنید. نسخه‌های Firebase Core 4.0.0، Analytics 12.0.0 و Crashlytics 5.0.0 با toolchain فعلی هماهنگ‌اند؛ ارتقا باید همراه بررسی native SDK باشد. حداقل iOS 15 است. DebugView و Crashlytics/symbolication باید جداگانه بررسی شوند. تست Adapterها اثبات دریافت داده در Firebase Console نیست.

## تست و CI

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --concurrency=2 --coverage
flutter build apk --release --no-pub
```

GitHub Actions همین بررسی‌ها را روی شاخه‌های `main` و `fix/**` اجرا و APK را به‌شکل Artifact منتشر می‌کند. نتیجه‌ی آخرین اجرای CI و فایل APK را از تب Actions مخزن دریافت کنید. تست UI خودکار جای تست پذیرش روی دستگاه واقعی را نمی‌گیرد.

[گزارش تست و روش پذیرش](docs/TEST_REPORT.md) شامل شواهد CI و سناریوهای دستی است. ابزارهای آماده‌سازی تصاویر در تاریخچه Git آرشیو شده‌اند؛ اجرای پروژه به آن‌ها نیاز ندارد.

## محدودیت‌های بررسی

- پیمایش در Profile Mode روی گوشی واقعی بررسی شده و کاهش Jank مشاهده شده است؛ آزمون کنترل‌شده همسان، peak memory گالری و پذیرش کامل Native هنوز تأیید نشده‌اند. جزئیات در [گزارش تست](docs/TEST_REPORT.md).
- Build iOS و رفتار Native آن در این گردش CI اجرا نشده است؛ سورس و پیکربندی iOS در Repository موجودند.
- ارسال واقعی Analytics/Crashlytics بدون Credential آزمایش نشده است.
- Build Release در CI، نصب و تجربه‌ی بصری روی دستگاه را تأیید نمی‌کند.

## منبع تصاویر

تصاویر محصولات از لیاتیم و CDN آن دریافت شده‌اند؛ حقوق تصاویر متعلق به صاحبان مربوطه است. استفاده در این دمو بر اساس تأیید ارائه‌شده توسط مالک پروژه است و مجوز مستقل بازنشر عمومی تأیید نشده است.
