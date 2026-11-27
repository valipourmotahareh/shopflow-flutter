# بررسی عملکرد و ظاهر برنامه — TASK 29

**وضعیت:** اندازه‌گیری دستگاهی انجام نشده؛ runtime performance تأییدنشده است.
تست widget/unit فقط correctness، layout و مرز rebuild را می‌سنجد، نه روانی دستگاه.

## محیط و روش

دستگاه واقعی Android، نسخه OS، RAM، refresh rate، DPR، اندازهٔ نمایشگر، text scale،
نسخه Flutter و شناسه commit/diff را ثبت کنید. با `flutter devices` شناسه را بگیرید:

```
flutter run --profile -d <device-id>
```

از APK debug برای نتیجهٔ performance استفاده نکنید. برای cold startup اجرای جدا با
`flutter run --profile --trace-startup -d <device-id>` انجام و خروجی trace را بیرون
Git نگه دارید. بین گذرهای سرد process را کامل متوقف کنید؛ دادهٔ برنامه را پاک
نکنید تا restore نیز سنجیده شود. یک گذر جدا با نصب پاک برای guest اولیه ثبت شود.

DevTools Performance برای UI/raster، و `adb shell dumpsys meminfo <applicationId>`
برای PSS/RSS قبل، حین و پس از سناریو استفاده شود. applicationId از
`android/app/build.gradle.kts` گرفته شود. heap/external، image cache و PSS اعداد
هم‌معنا نیستند. برای peak در طول سناریو نمونه‌برداری کنید؛ snapshot پایان کافی نیست.
هر سناریو سه بار سرد/گرم روی دستگاه معمول و کم‌حافظه تکرار شود.

## سناریوها

| سناریو | مراحل قابل تکرار | شواهد موردنیاز |
|---|---|---|
| راه‌اندازی | مهمان با storage پاک؛ سپس restart با cart/session/favorites ذخیره‌شده | زمان شروع تا Catalog قابل تعامل و ۲۰ محصول اول، trace و خطاهای restore |
| پیمایش | ۳۰ صفحه، حدود دو swipe کامل در ثانیه؛ سپس بازگشت سریع | تعداد اقلام بارشده، frame UI/raster، درخواست‌های تکراری، peak memory |
| Query | «تراست»، دسته skincare، بازه قیمت، هر چهار sort؛ ورود سریع سه عبارت و clear/reset | نتیجه و total صحیح، تأخیر از آخرین ورودی با debounce ۳۵۰ms، frame timeline، عدم پاسخ کهنه |
| تب‌ها | پس از scroll و فیلتر، Catalog→Cart→Favorites→Account→Catalog؛ ده بار | query/offset ثابت، یک Navigator و مالک state، memory پس از دورها |
| mutations | روی یک محصول چند tap سریع؛ سپس دو محصول متفاوت؛ login/cancel/retry favorite | عدم duplicate write، rebuild کنترل همان ID، stock و total درست |
| گالری | جست‌وجوی «آزمون گالری»، ۳۰۰ صفحه، zoom/pan/reset | روش کامل در IMAGE_PERFORMANCE.md؛ decode/peak/frame و خطاها |
| ناوبری تکراری | ۲۰ بار باز/بسته Details و inbox، لینک عمومی/محافظت‌شده و لغو login | stack و Back درست، عدم controller/resource ماندگار، memory قبل و بعد |

تعداد صفحات، مدت واقعی، بازهٔ نمونه‌برداری memory، baseline/peak/پس از خروج و
فریم‌های کند هر دستگاه در گزارش ثبت شود. بودجه فریم تابع refresh rate است؛
بودجه memory دستگاه هدف باید پیش از نتیجه‌گیری تعیین شود. حد عددی دلخواه را
الزام شرکت معرفی نکنید. نبود crash در یک اجرا، اثبات نبود OOM نیست.

## بازبینی ظاهری

عرض‌های ۳۲۰، ۳۶۰ و ۴۱۴، RTL و text scaleهای ۱، ۱٫۵ و ۲ را روی دستگاه/شبیه‌ساز
بازبینی کنید. Catalog در عرض کم و متن بزرگ یک‌ستونه می‌شود. جست‌وجو با keyboard،
sheet فیلتر با IME، خطا/empty/loading، badge، Login invalid/failure و Cart pending
را ببینید. اسکرین‌شات‌های تأییدشده با mode/ابعاد ثبت شوند. golden/widget test
جای تأیید بصری تجاری و دستگاه واقعی را نمی‌گیرد.

## محدودیت داده

۱۰٬۰۲۰ محصول و ۷۳۳ WebP حفظ شده‌اند. سه benchmark گالری ۱۰۰/۲۰۰/۳۰۰ فایل متمایز
موجود دارند؛ گالری واقعی seedها ۲–۹ فایل دارد. بازاستفادهٔ بین محصولات و اینکه
benchmark عکس یک کالای برنددار نیست، باید در نتیجه حفظ شود. Firebase live و iOS
بدون اجرای جداگانه تأیید نمی‌شوند.

## بررسی محیط و تلاش واقعی TASK 29

دستگاه متصل: Samsung SM A750F، Android 10 / API 29، نمایشگر ۱۰۸۰×۲۲۲۰،
density مؤثر ۴۸۰ و font_scale برابر ۱. دستگاه واقعی موجود بود؛ نبود دستگاه
دلیل انجام‌نشدن profile نیست.

اجرای `flutter build apk --profile --target-platform android-arm64` واقعاً تلاش شد،
ولی dependency موتور `io.flutter:arm64_v8a_profile` در cache نبود و دریافت از
`storage.googleapis.com` با خطای DNS (`nodename nor servname provided`) شکست خورد.
هیچ اجرای profile، trace frame یا اندازه‌گیری memory/startup معتبر ثبت نشد.
این خطای محیط، نتیجهٔ موفق build debug را باطل نمی‌کند و با performance defect
برنامه یکی نیست.

APK debug با `adb install -r` بدون uninstall یا پاک‌سازی داده نصب و از component
صریح `dev.motinadev.shopflow.MainActivity` اجرا شد. مشاهدهٔ واقعی Catalog، دو مشکل
فاصلهٔ کارت و کوتاه‌شدن label افزودن را نشان داد؛ ارتفاع اطلاعات و action فشردهٔ
کارت اصلاح شدند. این مشاهدهٔ محدود debug، گواه smooth scrolling، مصرف حافظه،
کیفیت تجاری کل اپ یا بررسی تمام مقیاس‌های متن نیست.

در بازبینی build نهایی روی همین گوشی، Catalog، NavigationBar، header شمار کل و
کنترل افزودنِ بدون ellipsis دیده شدند. پس از نصب مجدد debug یک بار Surface سیاه
با process/isolate فعال و بدون خطای Dart دیده شد؛ force-stop فقط process برنامه
و اجرای سرد، رابط را نمایش داد. علت قطعی تشخیص داده نشده است؛ این مورد نه به‌عنوان
bug رفع‌شده گزارش می‌شود و نه از آن نتیجهٔ frame-time گرفته می‌شود. آزمون lifecycle
تکراری در profile/release همچنان لازم است. تنظیمات سراسری دستگاه و storage پاک نشدند.

در log همین اجرای debug، هشدارهای Android Choreographer دربارهٔ skipped frames هنگام startup دیده شد. این دادهٔ کنترل‌نشدهٔ debug نه FPS Flutter در profile است و نه مبنای ادعای رفع کامل کندی؛ بررسی startup و frame timeline پس از رفع مانع artifact همچنان لازم است.
