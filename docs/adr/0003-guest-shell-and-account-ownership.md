# ADR-0003 — مرور مهمان، ناوبری و مالکیت داده

**وضعیت:** Accepted — مصوبهٔ TASK 29، ۲۰۲۶-۱۱-۲۷.

## مبنا و تفاوت با صورت‌مسئله

PRD الزام ماندگاری نشست/سبد/علاقه‌مندی را از صورت‌مسئله استخراج کرده، ولی سیاست
مهمان و مالکیت حساب را باز گذاشته بود. سیاست زیر تصمیم محصول مصوب TASK 29 است،
نه نقل مستقیم الزام اولیه. فایل اصلی هفت‌صفحه‌ای در مخزن موجود نیست؛ ارجاع
الزامات اصلی، متن استخراج‌شدهٔ `PRD.md` و `NFR.md` است.

## دسترسی

Catalog، Query، Details/Gallery، Cart و اعلان‌های محصول/عمومی عمومی‌اند.
ویرایش و فهرست Favorites، اطلاعات حساب و اعلان اختصاصی حساب نیازمند هویت‌اند.
آغاز برنامه تنها IO واقعی restore را منتظر می‌ماند؛ ورود یا تأخیر ساختگی ندارد.
تب حساب برای مهمان فرم ورود دارد؛ تب Favorites توضیح دسترسی و دکمهٔ ورود دارد.

درخواست favorite مهمان، ID اصلی را نگه می‌دارد. فقط پس از موفقیت ذخیرهٔ login،
`add` به‌صورت idempotent اجرا می‌شود؛ toggle مجدد عمل معوق نیست. درخواست‌های
هم‌زمان همان ID در app coalesce می‌شوند. لغو یا شکست login هیچ favorite اضافه
نمی‌کند. Cubit هم بدون user ID خواندن/نوشتن را رد می‌کند؛ حفاظت فقط UI نیست.

## مالکیت و persistence

Favorites با `shopflow.favorites.v2.<encoded-user-id>` جدا می‌شوند. v1 مالک معلوم
نداشت؛ خودکار به اولین کاربر واگذار یا حذف نمی‌شود. دادهٔ قدیمی در storage
قرنطینه می‌ماند تا سیاست مهاجرت صریحی ارائه شود. API تزریق repository ثابت در
MyApp فقط برای حساب demo سازگار نگه داشته شده؛ factory مالک‌دار برای چند هویت
وجود دارد. demo فعلی همچنان فقط یک حساب ساختگی دارد، نه registration جدید.

تغییر هویت، state فعال را فوراً پاک و نسل درخواست را عوض می‌کند. نوشتن پذیرفته‌شدهٔ
قبلی فقط با adapter مالک قبلی تمام می‌شود؛ پاسخ قدیمی به state کاربر جدید نمی‌رود.
Logout دادهٔ ذخیره‌شدهٔ حساب را حذف نمی‌کند؛ مهمان هیچ membership فعالی نمی‌بیند.
شکست persistence وضعیت موفق کاذب ایجاد نمی‌کند؛ retry پیش از mutation داده را
دوباره reconcile می‌کند. SharedPreferences غیرتراکنشی و فاقد محرمانگی سخت‌افزاری
است؛ این جداسازی namespace درون اپ است، نه امنیت backend واقعی.

Cart متعلق به نصب دستگاه است: همان `shopflow.cart.v1` برای مهمان و کاربر، بدون
merge، انتقال یا پاک‌سازی هنگام login/logout باقی می‌ماند. قیمت/موجودی همچنان از
catalog جاری reconcile می‌شوند. این تصمیم قطعیِ دموی تک‌دستگاه است، نه سبد ابری.

## ناوبری

یک Navigator و چهار مقصد Material NavigationBar: Catalog / Favorites / Cart /
Account. IndexedStack و یک CatalogCubit، کنترلر، query و scroll تب را حفظ می‌کنند.
root هنگام restore موقت offstage است، نه dispose. Details و inbox route روی shell
هستند؛ Cart بازشده از Details در همان stack باز می‌شود تا Back به محصول برگردد.
Back در تب غیر Catalog به Catalog برمی‌گردد؛ در route عادی pop می‌کند.

AppNavigation فقط callbackهای orchestration مشترک را عرضه می‌کند؛ Router/Cubit
عمومی یا Navigator تو در تو ندارد. لینک محافظت‌شده پس از login به مقصد اصلی
می‌رود؛ لغو، route قبلی را حفظ می‌کند. در لینک‌های سریع، آخرین مقصد برنده است؛
لینک عمومی ورودی جریان ورود باز را لغو می‌کند و favorite معوق اجرا نمی‌شود.
بازکردن مجدد همان مقصد بالای stack route تازه ایجاد نمی‌کند.

بستهٔ go_router در پروژه موجود نیست. با مصوبهٔ پرهیز از dependency غیرضروری،
Navigator موجود حفظ شد؛ ردیف تاریخی go_router در طرح اولیه با این تصمیم جایگزین است.

## شمار نتایج و performance

Repository شمار کل پس از ترکیب فیلترها و پیش از pagination را برمی‌گرداند؛ UI
آن را از loaded count حدس نمی‌زند. header ثابت هر دو را جدا نمایش می‌دهد.
Query همچنان روی main isolate با filter/sort قطعی انجام می‌شود؛ cache/isolate
بدون اندازه‌گیری اضافه نشده است. Catalog فقط یک‌بار تولید می‌شود.

buildWhen کنترل‌های هر محصول، membership/quantity همان ID و status مرتبط را
می‌سنجد. شروع/شکست pagination فقط footer را rebuild می‌کند. تغییر متن قبل از
debounce فقط controls را rebuild می‌کند. کپی state بدون products تازه، لیست immutable
قبلی را استفاده می‌کند. lazy sliver، decode محدود و ۷۳۳ WebP بدون تغییرند.

هیچ ادعای smooth scrolling یا کیفیت تجاریِ تأییدشده نداریم؛ مشاهدهٔ بصری روی
دستگاه و سناریوهای `APP_PERFORMANCE.md` و `IMAGE_PERFORMANCE.md` لازم‌اند.
