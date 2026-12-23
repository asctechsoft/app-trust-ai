-keep class com.asc.trustai.** { *; }
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# R8 full mode bỏ constructor rỗng mà Room gọi bằng reflection (WorkManager đi kèm SDK).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
