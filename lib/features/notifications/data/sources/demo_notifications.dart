import '../../../../core/navigation/app_destination.dart';
import '../../domain/entities/demo_notification.dart';

// Local, in-project demo messages; these do not represent received push events.
final List<DemoNotification> demoNotifications =
    List<DemoNotification>.unmodifiable([
      DemoNotification(
        id: 'demo-product-001',
        type: DemoNotificationType.product,
        title: 'یک محصول برای شما',
        message:
            'جزئیات و گالری شویندهٔ آبرسان سراوی را در کاتالوگ نمایشی ببینید.',
        timestamp: DateTime.utc(2026, 11, 26, 12),
        destination: const ProductDestination('cerave-hydrating-cleanser'),
      ),
      DemoNotification(
        id: 'demo-account-001',
        type: DemoNotificationType.account,
        title: 'پروفایل آزمایشی شما',
        message: 'برای مشاهدهٔ پروفایل، با حساب نمایشی ShopFlow وارد شوید.',
        timestamp: DateTime.utc(2026, 11, 26, 11),
        destination: const SectionDestination(AppSection.profile),
      ),
      DemoNotification(
        id: 'demo-general-001',
        type: DemoNotificationType.general,
        title: 'به ShopFlow خوش آمدید',
        message: 'محصولات آرایشی و بهداشتی کاتالوگ نمایشی را مرور کنید.',
        timestamp: DateTime.utc(2026, 11, 26, 10),
        destination: const SectionDestination(AppSection.catalog),
      ),
    ]);
