# Valley Rush Customer (com.valleyrush.customer) — R8 Full Mode ProGuard Rules
# Enables code shrinking, optimization, and obfuscation while keeping Flutter,
# Firebase, Mapbox, and Cashfree payment SDK reflection/JNI contracts intact.

-repackageclasses 'o'
-allowaccessmodification

# Application entry point & notification channel / refresh-rate setup
-keep class com.valleyrush.customer.MainActivity { *; }

# Cashfree Android PG SDK bridge & WebCheckout / UPI intent JS interfaces
-keep class com.cashfree.flutter_cashfree_pg_sdk.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Suppress benign JVM-only annotation warnings during R8
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
-dontwarn java.lang.invoke.StringConcatFactory
