abstract final class CatalogText {
  static const resultsUnavailable = 'نتایج در دسترس نیست';
  static const loadingResults = 'در حال دریافت نتایج…';
  static const loadMore = 'بارگذاری محصولات بیشتر';
  static const retryMore = 'تلاش دوباره برای محصولات بیشتر';
  static const allLoaded = 'همهٔ محصولات نمایش داده شد.';
  static const loadingProducts = 'بارگذاری محصولات';
  static const empty = 'محصولی پیدا نشد.';
  static const priceAscending = 'ارزان‌ترین';
  static const priceDescending = 'گران‌ترین';
  static const newestFirst = 'جدیدترین';
  static const oldestFirst = 'قدیمی‌ترین';
  static const search = 'جست‌وجوی نام محصول';
  static const clearSearch = 'پاک کردن جست‌وجو';
  static const filterButton = 'فیلتر و ترتیب';
  static const clearFilters = 'حذف همه';
  static const filterTitle = 'فیلتر و مرتب‌سازی';
  static const category = 'دسته‌بندی';
  static const allCategories = 'همهٔ دسته‌ها';
  static const minPrice = 'حداقل قیمت (تومان)';
  static const maxPrice = 'حداکثر قیمت (تومان)';
  static const invalidRange = 'حداکثر قیمت نباید کمتر از حداقل باشد.';
  static const sort = 'مرتب‌سازی';
  static const applyFilters = 'اعمال فیلترها';
  static const invalidPrice =
      'مبلغ نامنفی معتبر با حداکثر یک رقم اعشار وارد کنید.';
  static const detailsTitle = 'جزئیات محصول';
  static const loadingDetails = 'بارگذاری جزئیات محصول';
  static const description = 'توضیحات';
  static const specifications = 'مشخصات';
  static const closeGallery = 'بستن گالری';
  static const resetZoom = 'بازنشانی بزرگ‌نمایی';
  static const available = 'موجود';
  static const emptyGallery = 'تصویری در دسترس نیست.';
  static const fullscreen = 'نمایش تمام‌صفحه';
  static const loadFailed = 'بارگذاری محصولات انجام نشد. دوباره تلاش کنید.';
  static const loadMoreFailed =
      'بارگذاری محصولات بیشتر انجام نشد. دوباره تلاش کنید.';
  static const detailsFailed =
      'بارگذاری جزئیات محصول انجام نشد. دوباره تلاش کنید.';

  static String resultCount(int total, int loaded) =>
      '$total نتیجه · $loaded نمایش داده شده';

  static String sortLabel(String? label) => 'مرتب‌سازی: $label';

  static String searchLabel(String query) => 'جست‌وجو: $query';

  static String minimumLabel(String amount) => 'از $amount';

  static String maximumLabel(String amount) => 'تا $amount';

  static String stock(int quantity) => 'موجودی: $quantity';

  static String fullscreenLabel(String label) => 'نمایش تمام‌صفحه $label';

  static String imagePosition(int position, int total) =>
      'تصویر $position از $total';
  static String toman(String amount) => '$amount تومان';
}
