# device_calendar plugin uses Gson to deserialise platform channel responses.
# R8 strips/renames the model classes in release mode, causing null fields.
-keep class com.builttoroam.devicecalendar.** { *; }

# Keep Gson's TypeToken (used by many plugins for generic type resolution)
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
