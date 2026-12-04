# Room creates database implementations by reflection (Class.forName on the
# generated *_Impl class). WorkManager, pulled in by the Google Mobile Ads SDK,
# uses Room, so R8 must keep those classes and their no-arg constructors or the
# release build crashes at startup in androidx.startup.InitializationProvider.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
