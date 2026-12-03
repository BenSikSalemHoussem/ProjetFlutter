# Release shrinker rules.
# flutter_stripe: push provisioning classes are referenced but not shipped.
-dontwarn com.stripe.android.pushProvisioning.**
-keep class com.stripe.android.** { *; }
