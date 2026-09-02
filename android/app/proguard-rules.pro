# Flutter & Google Mobile Ads (AdMob) ProGuard Rules

# Keep AndroidX WorkManager and Room Database classes used by AdMob
-keep class androidx.work.** { *; }
-keep class androidx.work.impl.** { *; }
-keep class androidx.work.impl.WorkDatabase { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.room.** { *; }

-dontwarn androidx.work.**
-dontwarn androidx.room.**

# Keep Google Mobile Ads SDK classes
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
