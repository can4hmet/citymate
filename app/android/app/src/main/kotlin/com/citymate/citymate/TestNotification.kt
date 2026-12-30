package com.citymate.citymate

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** A device-only diagnostic. It carries no account, URL or caller-supplied text. */
internal class TestNotification(private val activity: MainActivity) {
    private val channelId = "citymate_test"
    private val testId = 2104

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "citymate/notifications").setMethodCallHandler { call, reply ->
            try {
                when (call.method) {
                    "timeZone" -> reply.success(java.util.TimeZone.getDefault().id)
                    "sendTest" -> reply.success(post())
                    "openChannel" -> reply.success(openChannel())
                    else -> reply.notImplemented()
                }
            } catch (_: RuntimeException) {
                reply.error("notification_unavailable", null, null)
            }
        }
    }

    private fun post(): String {
        if (Build.VERSION.SDK_INT >= 33 &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) return "blocked"
        val manager = NotificationManagerCompat.from(activity)
        if (!manager.areNotificationsEnabled()) return "blocked"
        var quiet = false
        if (Build.VERSION.SDK_INT >= 26) {
            val system = activity.getSystemService(NotificationManager::class.java)
                ?: return "failed"
            // Reuse the user's channel, including any muted or blocked settings.
            system.createNotificationChannel(
                NotificationChannel(channelId, "Test bildirimleri", NotificationManager.IMPORTANCE_HIGH)
                    .apply { description = "Yalnızca Ayarlar’dan başlattığın bildirim denemeleri." }
            )
            val channel = system.getNotificationChannel(channelId) ?: return "failed"
            if (channel.importance == NotificationManager.IMPORTANCE_NONE) return "channelBlocked"
            quiet = channel.importance < NotificationManager.IMPORTANCE_DEFAULT
        }

        val open = Intent(activity, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val tap = PendingIntent.getActivity(
            activity, testId, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notice = NotificationCompat.Builder(activity, channelId)
            .setSmallIcon(R.drawable.ic_stat_citymate)
            .setColor(Color.rgb(27, 114, 237))
            .setContentTitle("Test bildirimi")
            .setContentText("CityMate bildirimlerini bu cihazda görebiliyorsun.")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_SOUND)
            .setAutoCancel(true)
            .setContentIntent(tap)
            .build()
        try {
            // Repeated tests update the same entry instead of filling the tray.
            manager.notify(testId, notice)
        } catch (_: SecurityException) {
            return "blocked"
        }
        return if (quiet) "quiet" else "accepted"
    }

    private fun openChannel(): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val intent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
            .putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
        activity.startActivity(intent)
        return true
    }
}
