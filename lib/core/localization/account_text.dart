abstract final class AccountText {
  static const restoreSession = 'بازیابی نشست';
  static const restoringSessionLabel = 'بازیابی نشست آزمایشی';
  static const restoringSession = 'در حال بازیابی نشست آزمایشی…';
  static const loginTitle = 'ورود آزمایشی';
  static const demoAccountTitle = 'حساب نمایشی ShopFlow';
  static const demoAccountDescription =
      'این حساب ساختگی است و ورود به‌صورت آفلاین انجام می‌شود.';
  static const useDemoAccount = 'استفاده از حساب نمایشی';
  static const email = 'ایمیل';
  static const password = 'رمز عبور';
  static const togglePassword = 'نمایش یا پنهان کردن رمز';
  static const signingIn = 'در حال ورود…';
  static const signIn = 'ورود';
  static const profileTitle = 'پروفایل آزمایشی';
  static const demoProfileDescription =
      'این پروفایل ساختگی و مخصوص نمایش آفلاین برنامه است.';
  static const signingOut = 'در حال خروج…';
  static const signOut = 'خروج از حساب';
  static const signInToAccount = 'ورود به حساب';
  static const sessionSaveFailed = 'ذخیرهٔ نشست انجام نشد. دوباره تلاش کنید.';
  static const logoutSaveFailed = 'خروج از حساب ذخیره نشد. دوباره تلاش کنید.';
  static const sessionRestoreFailed =
      'بازیابی نشست آزمایشی انجام نشد. دوباره تلاش کنید.';
  static const emailRequired = 'ایمیل را وارد کنید.';
  static const emailInvalid = 'یک ایمیل معتبر وارد کنید.';
  static const passwordRequired = 'رمز عبور را وارد کنید.';
  static const invalidCredentials = 'ایمیل یا رمز عبور آزمایشی نادرست است.';

  static String demoCredentials(String email, String password) =>
      'ایمیل: $email\nرمز عبور: $password';

  static String profileId(String id) => 'شناسهٔ آزمایشی: $id';
}
