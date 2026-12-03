package com.example.afd_boss_organization;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;
import androidx.annotation.Nullable;
import androidx.core.app.NotificationCompat;

public class BotForegroundService extends Service {
    public static final String CHANNEL_ID = "tkg_futuristic_v5_channel";
    public static final int NOTIFICATION_ID = 5050;

    public static final String ACTION_START = "com.tkg.futuristic.v5.START_SERVICE";
    public static final String ACTION_STOP = "com.tkg.futuristic.v5.STOP_SERVICE";
    public static final String ACTION_REQUEST_BOT_STOP = "com.tkg.futuristic.v5.REQUEST_BOT_STOP";
    public static final String ACTION_RUNTIME_ENDED = "com.tkg.futuristic.v5.RUNTIME_ENDED";

    private String stopReason = "SERVICE_STOPPED";
    private boolean stopRequestedFromNotification = false;

    @Override
    public void onCreate() {
        super.onCreate();
        createNotificationChannel();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : null;

        if (ACTION_REQUEST_BOT_STOP.equals(action)) {
            stopRequestedFromNotification = true;
            stopReason = "NOTIFICATION_STOP";

            Intent stopReqIntent = new Intent(ACTION_REQUEST_BOT_STOP);
            stopReqIntent.setPackage(getPackageName());
            stopReqIntent.putExtra("reason", stopReason);
            sendBroadcast(stopReqIntent);

            stopForeground(STOP_FOREGROUND_REMOVE);
            stopSelf();
            return START_NOT_STICKY;
        }

        if (ACTION_STOP.equals(action)) {
            String reason = intent != null ? intent.getStringExtra("reason") : null;
            stopReason = (reason != null && !reason.isEmpty()) ? reason : "USER_STOP";
            stopForeground(STOP_FOREGROUND_REMOVE);
            stopSelf();
            return START_NOT_STICKY;
        }

        String interval = intent != null ? intent.getStringExtra("interval") : "wingo30sec";
        String intervalLabel = intent != null ? intent.getStringExtra("intervalLabel") : interval;
        if (interval == null) interval = "wingo30sec";
        if (intervalLabel == null || intervalLabel.isEmpty()) intervalLabel = interval;

        stopRequestedFromNotification = false;
        stopReason = "SERVICE_STOPPED";
        startForeground(NOTIFICATION_ID, buildNotification(intervalLabel));
        return START_STICKY;
    }

    private Notification buildNotification(String intervalLabel) {
        Intent stopIntent = new Intent(this, BotForegroundService.class);
        stopIntent.setAction(ACTION_REQUEST_BOT_STOP);

        int flags = PendingIntent.FLAG_UPDATE_CURRENT;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags |= PendingIntent.FLAG_IMMUTABLE;
        }
        PendingIntent stopPendingIntent = PendingIntent.getService(this, 1001, stopIntent, flags);

        Intent openAppIntent = new Intent(this, MainActivity.class);
        openAppIntent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent openPendingIntent = PendingIntent.getActivity(this, 1002, openAppIntent, flags);

        return new NotificationCompat.Builder(this, CHANNEL_ID)
                .setContentTitle("TKG Futuristic V5 Active")
                .setContentText("Interval: " + intervalLabel)
                .setSmallIcon(android.R.drawable.ic_media_play)
                .setContentIntent(openPendingIntent)
                .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop Bot", stopPendingIntent)
                .setOngoing(true)
                .build();
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "TKG Futuristic V5 Bot Runtime",
                    NotificationManager.IMPORTANCE_LOW
            );
            channel.setDescription("Keeps TKG Futuristic V5 round session active");
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
                manager.createNotificationChannel(channel);
            }
        }
    }

    @Override
    public void onDestroy() {
        Intent endedIntent = new Intent(ACTION_RUNTIME_ENDED);
        endedIntent.setPackage(getPackageName());
        endedIntent.putExtra("reason", stopRequestedFromNotification ? "NOTIFICATION_STOP" : stopReason);
        sendBroadcast(endedIntent);
        super.onDestroy();
    }

    @Nullable
    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
