# گزارش تست و پذیرش

## شواهد خودکار

[CI موفق نسخه بهینه‌سازی Thumbnail](https://github.com/valipourmotahareh/shopflow-flutter/actions/runs/46167575898)، commit `367c8969e0b476e750f20af74f275ec0b66f75ef`: lockfile، format، analyze، تست‌های Flutter، Android Release APK و upload موفق. وضعیت commit تحویلی را از [Actions](https://github.com/valipourmotahareh/shopflow-flutter/actions) بررسی کنید.

| حوزه | شواهد تست خودکار |
|---|---|
| Catalog | شمار ۱۰٬۰۲۰، filter/sort، pagination، query stale و retry |
| Gallery | ۱۰۰/۲۰۰/۳۰۰ فایل متمایز، مرزها، Cache Key، lazy widget count، zoom/reset و بازگشت |
| Cart/Favorites/Account | موجودی، مبلغ، mutation، persistence، ownership، login/logout |
| Notifications/Links | دسته‌ها، read/unread، مالکیت، gateway fake، parser و routing |
| Telemetry/DI | adapter و event dispatch، failure isolation، instance scope/disposal |

تست jumpToPage با pumpAndSettle اثبات Swipe سریع واقعی نیست؛ widget count سقف حافظه process را ثابت نمی‌کند.

## پذیرش دستی (وضعیت: هنوز کامل تأیید نشده)

| سناریو | معیار پذیرش |
|---|---|
| Startup و Catalog | نصب پاک/restore، ۳۰ صفحه پیمایش، query ترکیبی و reset، بدون داده تکراری یا پاسخ قدیمی |
| Gallery | جست‌وجوی «آزمون گالری»، هر سه گالری، عبور همه صفحات، swipe سریع، zoom/pan/double tap/reset، خروج و حفظ index؛ بدون تصویر اشتباه یا flicker محسوس |
| Cart و Favorites | کنترل stock و total، login معوق/لغو، logout و restart، جداسازی Favorites و حفظ Cart |
| Navigation | حفظ تب و scroll، Back، Deep Link محصول و بخش عمومی/محافظت‌شده، cold/warm start |
| UI | عرض‌های ۳۲۰/۳۶۰/۴۱۴، RTL، text scale ۱/۱٫۵/۲، keyboard، loading/error/retry/empty |
| Offline | حالت پرواز؛ کاتالوگ، تصاویر، ورود نمایشی و داده‌های محلی |

### اعلان Native

از زنگ Catalog وارد Inbox و ابزار اعلان نمایشی (آیکون آزمایشگاه) شوید. مجوز را درخواست کنید و هر سه نوع را ارسال کنید: محصول → Details، عمومی → Catalog، حساب (بعد از login) → Profile. بررسی read/unread، badge، تاریخچه پس از restart، رد/قبول مجوز، foreground/background/cold tap اعلان موجود، عدم تکرار هنگام restore، متن عمومی tray حساب و لغو اعلان خصوصی هنگام logout. برای cold tap از recent apps ببندید، نه Force Stop. اعلان تازه هنگام بسته بودن اپ انتظار نمی‌رود. Android و iOS جداگانه بررسی شوند.

### سنجش Performance

```bash
flutter run --profile -d <device-id>
adb shell dumpsys meminfo dev.motinadev.shopflow
```

مدل دستگاه، OS، RAM، refresh rate، DPR، نسخه Flutter و SHA را ثبت کنید. با DevTools زمان UI/raster و فریم کند، و با meminfo حافظه baseline/peak/پس از خروج را بسنجید؛ heap/external/cache و PSS/RSS یکسان نیستند. آزمون سرد/گرم برای Catalog و هر گالری ۱۰۰/۲۰۰/۳۰۰، پیمایش کامل رفت‌وبرگشت و Zoom در ابتدا/میانه/انتها، بازوبسته‌کردن متوالی؛ سرعت و تعداد صفحات واقعی ثبت شود. بودجه فریم متناسب refresh rate و بودجه حافظه متناسب دستگاه باشد. نسخه debug معیار Performance نیست.

## محدودیت‌ها و شواهد قبلی

- اجرای debug محدود قبلی روی Samsung SM A750F انجام شد؛ یک Surface سیاه پس از نصب مجدد با اجرای سرد رفع ظاهری شد و علت قطعی مشخص نیست. هشدار skipped frames مشاهده شد. تلاش profile به دلیل DNS دریافت engine artifact ناموفق بود؛ هیچ peak memory یا frame-time معتبر ثبت نشده است.
- در تست دستگاه، مشکل Zoom/Scroll، Flickering و Overflow گزارش و اصلاح شد؛ پذیرش کامل همه سناریوها هنوز ثبت نشده است.
- دو گزارش Profile Mode بعدی: Raster P50 از ۱۶٫۲۳ به ۱۰٫۰۶ ms، P95 از ۲۴٫۳۴ به ۱۹٫۲۶ ms و سهم فریم‌های Raster بالاتر از ۱۶٫۶۷ ms از ۴۶٫۲٪ به ۱۵٫۲٪ رسید. نمونه‌ها به‌ترتیب ۳۷۷ و ۲۴۴۱ فریم دارند و workload همسان تأیید نشده است؛ این اعداد نتیجه مشاهده‌شده‌اند، نه benchmark کنترل‌شده.
- نمونه Memory: Dart Heap گزارش‌شده ۱۸٫۴ MB، ۱۰٬۰۲۰ Product، ۳۰۰ ProductImageReference و ۵ نمونه ZoomableGalleryImageState. حافظه Native/GPU و نبود memory leak از این snapshot قابل اثبات نیست.
- iOS build و تست Native آن تأیید نشده؛ Firebase live به تنظیمات واقعی نیاز دارد. تست adapter اثبات ارسال نیست.
- تصاویر واقعی ۲–۹ عکس دارند؛ سه benchmark از تصاویر محصولات مختلف‌اند. حقوق استفاده عمومی تصاویر مستقلاً تأیید نشده است.
- APK دمو با تنظیمات امضای debug ساخته می‌شود؛ برای انتشار فروشگاهی امضای release واقعی لازم است.
