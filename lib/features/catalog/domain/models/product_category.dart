/// Category IDs shared by the mock catalog and customer-facing presentation.
const catalogCategoryLabels = <String, String>{
  'skincare': 'مراقبت پوست',
  'sunscreen': 'ضدآفتاب',
  'face-makeup': 'آرایش صورت',
  'eye-makeup': 'آرایش چشم',
  'lip-makeup': 'آرایش لب',
  'haircare': 'مراقبت مو',
  'body-care': 'مراقبت بدن',
  'fragrance': 'عطر',
  'oral-care': 'بهداشت دهان و دندان',
};

String productCategoryLabel(String categoryId) =>
    catalogCategoryLabels[categoryId] ?? 'سایر محصولات';
