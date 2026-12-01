# Razorpay (from Razorpay's Android integration guide)
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/*
-keepclasseswithmembers class * { public void onPayment*(...); }
# Crashlytics: readable stack traces
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
