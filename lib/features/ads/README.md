# Ads module (M5, student B banner, student C interstitial)

Spec: "google_mobile_ads with at least one banner and one interstitial —
**Google test IDs only**".

## Test IDs only

| What | ID | Where |
|---|---|---|
| App ID | `ca-app-pub-3940256099942544~3347511713` | `android/app/src/main/AndroidManifest.xml` (meta-data `com.google.android.gms.ads.APPLICATION_ID`) |
| Banner | `ca-app-pub-3940256099942544/6300978111` | `AppConfig.bannerAdUnitId` |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` | `AppConfig.interstitialAdUnitId` |

These are Google's public test IDs: no AdMob account is needed, and the ads
carry a "Test Ad" label. **Why the App ID must be in the manifest:** the Ads
SDK reads it when the app starts; without it the app crashes at launch.

## What the app does

- **Banner** (`widgets/banner_ad_widget.dart`): adaptive banner under the
  shell's tabs (all four tabs). It takes no space until an ad is loaded, and
  none if loading fails. Disposed with the widget.
- **Interstitial** (`services/ads_service.dart`): preloaded at startup
  (`AdsService.instance.init()` in `main.dart`, not awaited: ads never delay
  the first frame). Shown when the customer leaves the order confirmation
  screen ("Retour au menu", "Suivre" or Back), **at most once per order**,
  never while a payment runs (`paymentInProgress`, used by bonus B3), never
  after a notification tap. Reloaded after it closes.
- **Errors never block the app**: they are logged and ignored. A failed load
  is retried after 5 s, 15 s and 45 s (the first request after launch can
  fail while the ads WebView starts).

## Troubleshooting

- `Unable to obtain a JavascriptEngine` on every request: an ad-blocking
  **Private DNS / DNS app** on the phone (found on the demo phone). Turn it
  off for the demo.
- Nothing shows on the emulator: check its network (Chrome on the emulator).

## Files

| File | Role |
|---|---|
| `services/ads_service.dart` | init, interstitial preload / show once per order / retry |
| `widgets/banner_ad_widget.dart` | adaptive banner |
| `../shell/screens/home_shell.dart` | banner placement |
| `../orders/screens/order_confirmation_screen.dart` | interstitial trigger |
