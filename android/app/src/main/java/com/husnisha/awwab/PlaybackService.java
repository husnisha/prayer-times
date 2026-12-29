package com.husnisha.awwab;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;
import androidx.core.app.NotificationCompat;
import androidx.core.app.ServiceCompat;
import androidx.core.content.ContextCompat;

/** Runs only while a recitation is playing, so that the phone does not stop it when the screen goes off. */
public class PlaybackService extends Service {

    private static final String CHANNEL = "playback", STOP = "stop", TITLE = "title";
    private static final int ID = 7001;
    private static boolean running;

    static void start(Context c, String title) {
        try {
            ContextCompat.startForegroundService(c, new Intent(c, PlaybackService.class).putExtra(TITLE, title));
        } catch (RuntimeException e) { /* the phone does not allow it from the background: the sound goes on without it */ }
    }

    static void stop(Context c) { if (running) { c.stopService(new Intent(c, PlaybackService.class)); } }

    @Override
    public int onStartCommand(Intent intent, int flags, int id) {
        String title = intent == null ? "" : intent.getStringExtra(TITLE);
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel ch = new NotificationChannel(CHANNEL, getString(R.string.channel_playback), NotificationManager.IMPORTANCE_LOW);
            ch.setShowBadge(false);
            getSystemService(NotificationManager.class).createNotificationChannel(ch);
        }
        int keep = PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT;
        PendingIntent open = PendingIntent.getActivity(this, 1, new Intent(this, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), keep);
        PendingIntent halt = PendingIntent.getService(this, 2, new Intent(this, PlaybackService.class).setAction(STOP), keep);
        Notification n = new NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_awwab).setColor(0xFFC8963E)
            .setContentTitle(title == null || title.isEmpty() ? getString(R.string.app_name) : title)
            .setContentText(getString(R.string.playing)).setContentIntent(open).setOngoing(true).setSilent(true)
            .addAction(0, getString(R.string.pause), halt).build();
        ServiceCompat.startForeground(this, ID, n, Build.VERSION.SDK_INT >= 29 ? ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK : 0);
        running = true;
        if (intent == null || STOP.equals(intent.getAction())) {
            if (intent != null) { AwwabBridgePlugin.pause(); }
            stopSelf();
        }
        return START_NOT_STICKY;
    }

    @Override
    public void onDestroy() { running = false; super.onDestroy(); }

    @Override
    public void onTaskRemoved(Intent root) { stopSelf(); super.onTaskRemoved(root); }

    @Override
    public IBinder onBind(Intent intent) { return null; }
}
