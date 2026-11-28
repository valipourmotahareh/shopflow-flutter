abstract final class NotificationText {
  static const wrongOwner = 'این اعلان در حساب فعلی در دسترس نیست.';
  static const openFailed = 'اعلان در دسترس نیست یا ثبت خواندن آن انجام نشد.';
  static const platformUnavailable =
      'اعلان دستگاه در دسترس نیست؛ صندوق داخل برنامه فعال می‌ماند.';
  static const restoreFailed = 'بازیابی اعلان‌ها انجام نشد. دوباره تلاش کنید.';
  static const cleanupFailed =
      'پاک‌سازی اعلان دستگاه انجام نشد. متن اعلان حساب در دستگاه عمومی و محافظت‌شده است.';
  static const permissionUnavailable =
      'مجوز یا نمایش اعلان دستگاه در دسترس نیست.';
  static const accountRequired = 'برای اعلان حساب ابتدا وارد حساب شوید.';
  static const saveFailed =
      'ذخیرهٔ اعلان انجام نشد؛ دریافت موفق گزارش نشد. دوباره تلاش کنید.';
  static const savedWithoutPermission =
      'اعلان در صندوق ذخیره شد؛ مجوز اعلان دستگاه داده نشده است.';
  static const savedAndRequested =
      'اعلان ذخیره شد و درخواست نمایش در دستگاه ارسال شد.';
  static const displayFailed = 'اعلان ذخیره شد؛ نمایش دستگاه ناموفق بود.';
  static const readFailed = 'ثبت خواندن اعلان انجام نشد. دوباره تلاش کنید.';
  static const inboxTitle = 'اعلان‌های نمایشی';
  static const demoControls = 'ابزار اعلان نمایشی';
  static const restoring = 'بازیابی اعلان‌ها';
  static const permissionHint =
      'مجوز اعلان دستگاه داده نشده؛ تاریخچه و دریافت داخل برنامه فعال است.';
  static const empty = 'اعلانی برای نمایش وجود ندارد.';
  static const read = 'خوانده‌شده';
  static const unread = 'خوانده‌نشده';
  static const demoHint =
      'هر دکمه یک دریافت محلی تازه ایجاد می‌کند؛ این ابزار push سرور نیست.';
  static const sendProduct = 'ارسال اعلان محصول';
  static const sendGeneral = 'ارسال اعلان عمومی';
  static const sendAccount = 'ارسال اعلان حساب';
  static const accountSignIn = 'برای اعلان حساب وارد شوید';
  static const requestPermission = 'درخواست مجوز اعلان دستگاه';
  static const inbox = 'اعلان‌ها';
  static const productChannelDescription = 'اعلان‌های نمایشی محصول';
  static const generalChannel = 'پیام‌های عمومی';
  static const generalChannelDescription = 'پیام‌های عمومی نمایشی شاپ‌فلو';
  static const accountChannelDescription = 'اعلان‌های خصوصی نمایشی حساب';
  static const privateTitle = 'پیام حساب کاربری ShopFlow';
  static const privateMessage = 'برای مشاهده، وارد حساب مرتبط شوید.';

  static String summary(int total, int unread) =>
      '$total اعلان · $unread خوانده‌نشده';

  static String unreadCount(int count) => 'اعلان‌ها؛ $count خوانده‌نشده';
}
