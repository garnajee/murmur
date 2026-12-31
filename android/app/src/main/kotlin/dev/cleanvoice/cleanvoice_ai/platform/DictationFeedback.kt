package dev.cleanvoice.cleanvoice_ai.platform

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.widget.Toast
import dev.cleanvoice.cleanvoice_ai.R
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class DictationFeedback(private val context: Context) {
    fun vibrate(enabled: Boolean, completed: Boolean = false) {
        if (!enabled) return
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Vibrator::class.java)
        } ?: return
        if (!vibrator.hasVibrator()) return
        val duration = if (completed) 55L else 35L
        val amplitude = if (completed) 220 else 180
        vibrator.vibrate(
            VibrationEffect.createOneShot(duration, amplitude),
        )
    }

    // Called on the main thread, only when automatic insertion is disabled.
    fun copyAndNotify(text: String) {
        context.getSystemService(ClipboardManager::class.java)
            .setPrimaryClip(ClipData.newPlainText("Murmur", text))
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, context.getString(R.string.clipboard_channel), NotificationManager.IMPORTANCE_LOW),
        )
        val permissionGranted = Build.VERSION.SDK_INT < 33 || ContextCompat.checkSelfPermission(
            context, Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        val channelEnabled = manager.getNotificationChannel(CHANNEL)?.importance !=
            NotificationManager.IMPORTANCE_NONE
        if (!permissionGranted || !manager.areNotificationsEnabled() || !channelEnabled) {
            Toast.makeText(context, context.getString(R.string.clipboard_toast), Toast.LENGTH_SHORT).show()
            return
        }
        manager.notify(
            2402,
            NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_menu_edit)
                .setContentTitle("Murmur")
                .setContentText(context.getString(R.string.clipboard_notification))
                .setSilent(true)
                .setAutoCancel(true)
                .setTimeoutAfter(10_000)
                .build(),
        )
    }

    companion object {
        private const val CHANNEL = "cleanvoice_clipboard"
    }
}
