# ADR-0001 — سبک معماری

**وضعیت:** Accepted  
**تاریخ:** ۱۴۰۵/۰۹/۰۵

## Context

ShopFlow قابلیت‌های نسبتاً مستقل Catalog، Cart، Favorites، Account و Notifications دارد. قوانین موجودی و مبلغ باید مستقل از UI تست شوند؛ همچنین منبع داده محصولات در این آزمون آزمایشی است ولی نباید ساختار نمایش را به نوع منبع داده وابسته کند.

## Options

1. **Page-centric:** ساخت سریع، اما خطر ترکیب UI، ذخیره‌سازی و منطق محصول.
2. **Clean Architecture با Abstraction برای هر عملیات:** مرزهای زیاد، اما کلاس‌ها و مسئولیت‌های بی‌فایده در دامنه ساده ایجاد می‌کند.
3. **Feature-first + Clean Architecture متناسب با نیاز:** مرزهای واضح بین Presentation، Domain و Data و انتزاع فقط برای نیازهای واقعی.

## Decision

**گزینه ۳.** دلیل اصلی: Cohesion قابلیت‌ها، جداسازی منطق کسب‌وکار، تست‌پذیری و استقلال منبع داده. محدودیت ۷۲ ساعت صرفاً قید اجراست، نه مبنای انتخاب.

## Dependency Injection

GetIt is used only at the per-app composition root to register and resolve shared dependencies; feature constructors continue to receive explicit dependencies. A fresh GetIt instance per app avoids test/global-state leakage. App-scoped Cubits are disposed by the composition root.

## Consequences

- مثبت: هر Feature قابل ردیابی و تست است؛ تعویض منبع داده نیازمند بازنویسی UI نیست.
- هزینه: نیازمند رعایت دقیق وابستگی‌ها؛ معماری بیش‌ازحد لایه‌بندی‌شده ممنوع است.
- قانون: UseCase و Interface فقط در محل ارزش واقعی تعریف شوند.

## Verification

اولین مسیر عمودی فهرست تا جزئیات بررسی شود: UI فاقد منطق Query/IO و سبد خرید فاقد محاسبه قیمت در Widget باشد؛ Unit Test برای قوانین اصلی وجود داشته باشد.
