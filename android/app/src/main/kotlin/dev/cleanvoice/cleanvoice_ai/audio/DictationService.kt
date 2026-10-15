package dev.cleanvoice.cleanvoice_ai.audio

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import dev.cleanvoice.cleanvoice_ai.MainActivity
import dev.cleanvoice.cleanvoice_ai.R
import dev.cleanvoice.cleanvoice_ai.platform.NativeRuntime

class DictationService : Service() {
    private lateinit var runtime: NativeRuntime

    override fun onCreate() {
        super.onCreate()
        runtime = NativeRuntime.get(this)
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != ACTION_TOGGLE) return START_NOT_STICKY

        if (!runtime.isRecording) {
            startForeground(NOTIFICATION_ID, notification())
        }
        runtime.toggleGlobalDictation {
            if (!runtime.isGlobalRecording) {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                getString(R.string.dictation_channel_name),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = getString(R.string.dictation_notification_text)
                setSound(null, null)
            },
        )
    }

    private fun notification() = NotificationCompat.Builder(this, CHANNEL_ID)
        .setSmallIcon(android.R.drawable.ic_btn_speak_now)
        .setContentTitle(getString(R.string.dictation_notification_title))
        .setContentText(getString(R.string.dictation_notification_text))
        .setOngoing(true)
        .setSilent(true)
        .setContentIntent(
            PendingIntent.getActivity(
                this,
                0,
                Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ),
        )
        .build()

    companion object {
        private const val ACTION_TOGGLE = "dev.cleanvoice.action.TOGGLE_DICTATION"
        private const val CHANNEL_ID = "cleanvoice_dictation"
        private const val NOTIFICATION_ID = 2401

        fun toggle(context: Context) {
            val intent = Intent(context, DictationService::class.java).setAction(ACTION_TOGGLE)
            ContextCompat.startForegroundService(context, intent)
        }
    }
}
