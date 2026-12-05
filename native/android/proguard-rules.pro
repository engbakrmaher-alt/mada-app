# WorkManager و Room (تستخدمهما ويدجت «كلمة اليوم»): R8 يحذف منشئ قاعدة البيانات فيتوقف التطبيق عند الفتح
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-keep class androidx.glance.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class com.lisan.lisan.WordWidgetProvider { *; }
