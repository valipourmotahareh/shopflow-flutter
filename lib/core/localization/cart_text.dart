abstract final class CartText {
  static const restore = 'بازیابی سبد خرید';
  static const saving = 'در حال ذخیرهٔ سبد خرید';
  static const restoreHint =
      'برای بررسی آخرین وضعیت ذخیره‌شده، سبد را بازیابی کنید.';
  static const empty = 'سبد خرید شما خالی است.';
  static const restoreShort = 'بازیابی سبد';
  static const cannotAdd = 'افزودن ممکن نیست';
  static const stockLimit = 'سقف موجودی';
  static const add = 'افزودن';
  static const addToCart = 'افزودن به سبد';
  static const restoreFailed = 'بازیابی سبد خرید انجام نشد. دوباره تلاش کنید.';
  static const operationFailed =
      'انجام عملیات سبد خرید ممکن نشد. دوباره تلاش کنید.';
  static const remove = 'حذف';
  static const notInCart = 'محصول در سبد خرید نیست.';
  static const outOfStock = 'این محصول موجود نیست.';
  static const quantityExceedsStock =
      'تعداد درخواستی بیشتر از موجودی محصول است.';

  static String totalCount(int count) => 'تعداد کل: $count';

  static String totalAmount(String amount) => 'مبلغ کل: $amount';

  static String addQuantity(int quantity) => 'افزودن ($quantity)';

  static String unitPrice(String price) => 'قیمت واحد: $price';

  static String increment(String productName) => 'افزایش تعداد $productName';

  static String quantity(int count) => 'تعداد: $count';

  static String removeLast(String productName) => 'حذف آخرین عدد $productName';

  static String decrement(String productName) => 'کاهش تعداد $productName';

  static String itemTotal(String amount) => 'جمع این محصول: $amount';
}
