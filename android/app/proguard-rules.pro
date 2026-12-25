# Plugins ship their own consumer rules. The widget classes are kept through
# their manifest entries, and their names must not change: placed widgets
# address them.
-keep class mymovo.mypp.widget.** { *; }

# WorkManager (pulled in by play-services-ads) creates its Room database by
# reflection on the generated *_Impl class; R8 full mode strips it otherwise
# and the app dies in androidx.startup before the first frame.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
