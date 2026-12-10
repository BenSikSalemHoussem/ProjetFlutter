/// App-wide constants. The Stripe secret key never goes here: it lives only
/// in the laptop worker (worker/.env). The Gemini key (bonus B2) is in
/// lib/bonus/ai/gemini_key.dart.
class AppConfig {
  AppConfig._();

  /// Shown in Settings. Keep in sync with `version:` in pubspec.yaml.
  static const String appVersion = '1.0.0';

  /// TheMealDB free test key "1" (used from M2).
  static const String mealDbBaseUrl = 'https://www.themealdb.com/api/json/v1/1';

  /// Google's official AdMob TEST unit IDs (used from M5). Never real IDs.
  static const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';

  /// Stripe publishable TEST key (bonus B3). Public by design: it can only
  /// open a payment sheet; creating and checking payments needs the secret
  /// key, which stays in the laptop worker.
  static const String stripePublishableKey = 'pk_test_51Uib6uQdvyIKJ1N3UF6JbsS41VwfW90kEhP856rI2cWV0gjkHwJasfCJyLVocZSHz8yjkjahc6Uc2mHgm4N26pvB00ras3pZX6';

  /// Android notification channel, same id as the manifest default.
  static const String notificationChannelId = 'orders_channel';

  /// Languages the app supports, in the order shown in Settings.
  static const List<String> supportedLanguageCodes = ['fr', 'en', 'ar'];
}
