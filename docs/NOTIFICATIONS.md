# اعلان‌های محلی نمایشی — TASK 30

## دامنه و معماری

این قابلیت شبیه‌سازی دریافت درون برنامه و نمایش **local notification** است؛ push
سرور، FCM، زمان‌بندی و دریافت پیام تازه در حالت بسته‌بودن برنامه ندارد. فقط کلیک
روی اعلانی که قبلاً به سیستم تحویل داده شده می‌تواند برنامهٔ بسته را باز کند.
بازکردن صندوق، restore، login و restart اعلان تازه یا analytics دریافت ایجاد نمی‌کنند.

- `MockNotificationSource` از سه template ثابت، محتوای قطعی و مقصد typed می‌سازد.
  هر trigger مستقل ID و OS ID جدید از sequence پایدار و زمان واقعی UTC دریافت می‌گیرد.
- یک `SharedPreferencesNotificationRepository` در composition root: کلید نسخه‌دار
  `shopflow.notifications.v1` شامل history، مالک، read/unread و nextId است. یک snapshot
  و صف عملیات از lost update در همان instance جلوگیری می‌کنند. `receive` همان ID
  را دوباره ذخیره نمی‌کند؛ تعارض OS ID و دادهٔ خراب خطای صریح دارند.
- `load(userId)` فقط عمومی‌ها و خصوصی‌های همان مالک را برمی‌گرداند؛ Cubit مالکیت
  جدید را فوری اعمال و پاسخ‌های قدیمی را نادیده می‌گیرد. Logout تاریخچه را حذف نمی‌کند.
  دادهٔ عمومی و وضعیت خواندن آن متعلق به نصب دستگاه است. دادهٔ حساب فقط در UI همان
  حساب ظاهر می‌شود. SharedPreferences رمزگذاری/امنیت backend یا تراکنش چندفرایندی نیست.
- یک `NotificationsCubit` app-scoped، statusهای sealed Equatable مستقل برای restore،
  عملیات و permission/platform دارد. لیست immutable و unread count مشتق‌شده‌اند.
- `SystemNotificationGateway` مرز قابل تزریق پلتفرم است؛ implementation آن در Data و
  وابسته به `flutter_local_notifications 19.5.0` است. Domain به plugin وابسته نیست.
- payload نسخه‌دار فقط ID و hint مالک دارد؛ URL/route از payload پذیرفته نمی‌شود.
  مقصد فقط از رکورد ذخیره‌شدهٔ قابل‌دسترسی resolve می‌شود. malformed/unknown/owner
  mismatch بدون نمایش محتوای خصوصی رد می‌شود.
- `AppNavigation.openNotification` برای صندوق و system tap یک مسیر مشترک دارد؛
  همان Navigator موجود حفظ شده است. درخواست‌های هم‌زمان همان ID coalesce می‌شوند؛
  مقصد بالای stack دوباره push نمی‌شود. حساب مهمان پس از ورود موفق ادامه می‌یابد؛
  لغو ورود هیچ read/open ثبت نمی‌کند. ورود کاربر دیگر مقصد خصوصی را باز نمی‌کند.

## مجوز و نمایش سیستم

Android: `POST_NOTIFICATIONS`، آیکون تک‌رنگ `ic_stat_shopflow` و سه channel high
با IDهای `shopflow_product_v1`، `shopflow_general_v1` و `shopflow_account_v1`.
Java 11 موجود حفظ شده و core library desugaring با `desugar_jdk_libs:2.1.4` فعال است.
SDK/AGP موجود مطابق حداقل‌های نسخهٔ انتخاب‌شده‌اند؛ build بومی در این کار اجرا نشده.
Exact alarm، receiver زمان‌بندی و background service لازم نیستند و اضافه نشده‌اند.

iOS: delegate مرکز اعلان در AppDelegate؛ alert/badge/sound با درخواست صریح کاربر،
نمایش foreground با alert/banner/list. prompt هنگام startup نمایش داده نمی‌شود؛
دکمهٔ مجوز یا نخستین trigger آن را درخواست می‌کند. در iOS و Android 13+، رد مجوز
صندوق را از کار نمی‌اندازد؛ برای تغییر تصمیم ممکن است Settings سیستم لازم باشد.
خاموش‌کردن یک channel، Focus/DND یا تنظیمات سازنده هم می‌تواند نمایش را محدود کند.
موفقیت `show` فقط پذیرش درخواست SDK است، نه اثبات مشاهده توسط کاربر.

متن اعلان حساب در tray همیشه عمومی («برای مشاهده، وارد حساب مرتبط شوید») است،
نه متن خصوصی inbox. در logout/تغییر مالک، OS IDهای خصوصی نامرتبط لغو می‌شوند؛ حتی
اگر cancellation شکست بخورد متن خصوصی بیرون inbox افشا نمی‌شود. روی Android
visibility خصوصی نیز تنظیم شده است. پاک‌شدن history توسط سیستم/کاربر باعث می‌شود
payload قدیمی قابل resolve نباشد، نه اینکه خود payload مجوز دسترسی ایجاد کند.

Body tap در foreground/background از callback پلاگین می‌آید؛ cold launch از
`getNotificationAppLaunchDetails`. payload یکسان launch/callback فقط یک‌بار در adapter
مصرف می‌شود. این ادعا شامل remote delivery، background action button یا کار زمان‌بندی‌شده نیست.

## Analytics و شکست‌ها

`notification_received` فقط پس از **ذخیرهٔ موفق یک دریافت جدید**؛ `notification_open`
فقط پس از **تعامل صریح و ثبت موفق خواندن**. پارامترهای داخلی همان
`notification_id` و `notification_type` هستند؛ مالک/متن خصوصی ثبت نمی‌شوند.
بازکردن مجدد آگاهانهٔ یک ردیف می‌تواند یک open تازه باشد؛ rebuild/restore نیست.
نگاشت داخلی Firebase به `demo_notification_open` همچنان فقط در adapter Analytics است.
شکست Analytics مانع عملیات/ناوبری نیست. شکست storage موفق گزارش نمی‌شود؛ شکست
permission/OS display تاریخچهٔ ذخیره‌شده را حذف نمی‌کند و پیام قابل‌مشاهده دارد.

SharedPreferences غیرتراکنشی است: crash بین ذخیره، analytics و نمایش OS تضمین
exactly-once بین این سیستم‌ها نمی‌دهد. restore عمداً اعلان را دوباره به tray/analytics
نمی‌فرستد. snapshot فعلاً سقف/پاک‌سازی خودکار ندارد؛ مناسب تاریخچهٔ کوچک دمو است.

## مراحل دقیق پذیرش دستی (در این کار اجرا نشده)

1. نصب دارای دادهٔ قدیمی را نگه دارید؛ از Catalog روی زنگ بزنید. در نصب تازه صندوق
   خالی/شمار صفر است. بستن و بازکردن صندوق یا restart نباید ردیف تازه بسازد.
2. در AppBar صندوق روی آیکون آزمایشگاه «ابزار اعلان نمایشی» بزنید. کنترل‌ها جدا از
   لیست عادی در bottom sheet هستند. «درخواست مجوز اعلان دستگاه» را بزنید و اجازه دهید.
3. **محصول:** «ارسال اعلان محصول» را یک‌بار بزنید؛ sheet را ببندید. ردیف تازه با زمان
   جاری و unread اضافه می‌شود، badge یک واحد افزایش می‌یابد و درخواست tray ارسال
   می‌شود. روی ردیف یا اعلان دستگاه بزنید: Details محصول `liateam-p01-01` باز می‌شود؛
   ردیف read و badge یک واحد کمتر می‌شود. Back به مسیر قبلی می‌رود.
4. **عمومی:** sheet را باز و «ارسال اعلان عمومی» را بزنید. روی ردیف/اعلان بزنید؛
   Catalog باز می‌شود. read/unread مستقل از محصول و ID تازه است.
5. **حساب:** مهمان دکمهٔ ارسال غیرفعال و لینک ورود دارد. با حساب نمایشی موجود وارد
   شوید (`demo@shopflow.example` / `ShopFlowDemo123!`)، سپس «ارسال اعلان حساب» را بزنید.
   tray فقط پیام عمومی ورود دارد؛ ردیف داخل حساب متن کامل و مقصد Profile دارد.
   مهمان/هویت دیگر نباید ردیف خصوصی را ببیند. پس از logout اعلان خصوصی tray لغو
   و ردیف از state فعال حذف می‌شود. login دوباره باید همان history/read را برگرداند.
6. هر سه trigger را چندبار و سریع امتحان کنید: هر ارسال پذیرفته‌شده ID تازه دارد،
   state در حین عملیات دکمه‌ها را غیرفعال می‌کند؛ هیچ ردیف با ID تکراری ساخته نمی‌شود.
7. مجوز را در تنظیمات سیستم رد کنید و trigger محصول/عمومی را بزنید: history و badge
   کار می‌کنند، پیام رد مجوز دیده می‌شود، انتظار tray نداشته باشید. با بازگرداندن مجوز
   و trigger تازه درخواست نمایش جدید ارسال می‌شود؛ گذشته replay نمی‌شود.
8. برای **foreground tap** در برنامه بمانید و اعلان را از notification center باز کنید.
   برای **background tap** ابتدا یک trigger بدهید، Home را بزنید و اعلان را باز کنید.
   برای **cold launch** ابتدا اعلان عمومی/محصول بسازید، برنامه را از recent apps ببندید
   (نه Force Stop) و همان اعلان باقی‌مانده را باز کنید. محصول/مقصد درست، یک Navigator و
   یک route انتظار می‌رود؛ restart معمولی نباید اعلان دریافت‌شدهٔ تازه ثبت کند.
9. برای pending auth، یک اعلان حساب موجود را زمانی که نشست نیاز به ورود دارد باز
   کنید (logout صریح آن اعلان را لغو می‌کند). ورود موفق فقط مالک درست را ادامه می‌دهد؛
   لغو ورود/مالک نامرتبط محتوا را باز نمی‌کند. این مسیر با fake launch در تست دائمی
   پوشش داده شده؛ ساخت دستی وضعیت انقضای نشست در دموی فعلی کنترل جداگانه ندارد.
10. یک ردیف را بخوانید، برنامه را ببندید و دوباره باز کنید: history/read/unread و badge
    حفظ می‌شوند. در دستگاه واقعی Android و iOS، prompt، channel، foreground banner،
    tray taps و cancellation باید جداگانه تأیید شوند؛ widget/channel tests جایگزین آن نیستند.

تست‌ها از clock و SharedPreferences درون‌حافظه‌ای، gateway fake و channel mock استفاده
می‌کنند؛ هیچ app/emulator اجرا، native build یا دریافت زندهٔ Firebase در TASK 30 تأیید نشده است.
