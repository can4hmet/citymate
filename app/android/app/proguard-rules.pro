# app_links 7.0.0 logs the full callback URL, including its temporary code.
# Remove two-argument debug logging in optimized Android release builds.
-assumenosideeffects class android.util.Log {
    public static int d(java.lang.String, java.lang.String);
}
