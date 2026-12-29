package com.husnisha.awwab;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.SystemClock;
import android.view.View;
import android.widget.RemoteViews;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** The times the page has worked out, and how the widgets show them. */
final class WidgetData {

    private static final String STORE = "awwab.widget", KEY = "data";
    private static final int[] CHIP = { R.id.chip0, R.id.chip1, R.id.chip2, R.id.chip3, R.id.chip4, R.id.chip5 };
    private static final int[] NAME = { R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4, R.id.name5 };
    private static final int[] TIME = { R.id.time0, R.id.time1, R.id.time2, R.id.time3, R.id.time4, R.id.time5 };

    private WidgetData() {}

    static void save(Context c, String json) { c.getSharedPreferences(STORE, Context.MODE_PRIVATE).edit().putString(KEY, json).apply(); }

    /** One moment as the widgets need it; "day" is null when there are no times left to show. */
    private static final class Now {
        JSONObject all, labels, day;
        JSONArray names;
        int next;
        long at;
        boolean rtl;
        String nextTime = "";
    }

    private static Now read(Context c) {
        Now n = new Now();
        String json = c.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString(KEY, null);
        if (json == null) { return n; }
        try {
            n.all = new JSONObject(json);
            n.labels = n.all.getJSONObject("labels");
            n.names = n.all.getJSONArray("names");
            n.rtl = !"en".equals(n.all.optString("lang"));
            JSONArray days = n.all.getJSONArray("days");
            long now = System.currentTimeMillis();
            for (int d = 0; d < days.length(); d++) {
                JSONObject day = days.getJSONObject(d);
                JSONArray t = day.getJSONArray("t");
                for (int k = 0; k < t.length(); k++) {
                    // Sunrise is shown in the row but is not a prayer to count down to.
                    if (k == 1 || t.getLong(k) * 1000 <= now) { continue; }
                    n.day = day; n.next = k; n.at = t.getLong(k) * 1000; n.nextTime = day.getJSONArray("s").getString(k);
                    return n;
                }
            }
        } catch (JSONException e) { n.day = null; }
        return n;
    }

    private static PendingIntent open(Context c) {
        return PendingIntent.getActivity(c, 0, new Intent(c, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    private static void fill(Context c, RemoteViews v, Now n) throws JSONException {
        v.setOnClickPendingIntent(R.id.root, open(c));
        v.setInt(R.id.root, "setLayoutDirection", n.all == null || n.rtl ? View.LAYOUT_DIRECTION_RTL : View.LAYOUT_DIRECTION_LTR);
        boolean ok = n.day != null;
        v.setViewVisibility(R.id.body, ok ? View.VISIBLE : View.GONE);
        v.setViewVisibility(R.id.note, ok ? View.GONE : View.VISIBLE);
        v.setTextViewText(R.id.city, n.all == null ? c.getString(R.string.app_name) : n.all.optString("city"));
        if (!ok) { v.setTextViewText(R.id.note, n.labels == null ? c.getString(R.string.widget_open) : n.labels.optString("open")); return; }
        v.setTextViewText(R.id.next, n.names.getString(n.next));
        v.setTextViewText(R.id.time, n.nextTime);
        v.setChronometerCountDown(R.id.left, true);
        v.setChronometer(R.id.left, SystemClock.elapsedRealtime() + n.at - System.currentTimeMillis(), null, true);
    }

    static RemoteViews small(Context c) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_next);
        Now n = read(c);
        try {
            fill(c, v, n);
            if (n.day != null) { v.setTextViewText(R.id.label, n.labels.optString("next")); }
        } catch (JSONException e) { /* the layout's own words stay */ }
        return v;
    }

    static RemoteViews day(Context c) {
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_day);
        Now n = read(c);
        try {
            fill(c, v, n);
            if (n.day != null) {
                v.setTextViewText(R.id.hijri, n.day.optString("h"));
                JSONArray s = n.day.getJSONArray("s");
                for (int k = 0; k < CHIP.length; k++) {
                    boolean on = k == n.next;
                    v.setTextViewText(NAME[k], n.names.getString(k));
                    v.setTextViewText(TIME[k], s.getString(k));
                    v.setInt(CHIP[k], "setBackgroundResource", on ? R.drawable.widget_chip_on : R.drawable.widget_chip);
                    v.setTextColor(NAME[k], on ? 0xFF1B1204 : 0xFFA8B8D6);
                    v.setTextColor(TIME[k], on ? 0xFF1B1204 : 0xFFF5EEDC);
                }
            }
        } catch (JSONException e) { /* the layout's own words stay */ }
        return v;
    }

    /** Draws every widget again, and asks to be woken when the next prayer begins. */
    static void refresh(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        if (m == null) { return; }
        ComponentName a = new ComponentName(c, NextPrayerWidget.class), b = new ComponentName(c, DayTimesWidget.class);
        boolean any = false;
        if (m.getAppWidgetIds(a).length > 0) { m.updateAppWidget(a, small(c)); any = true; }
        if (m.getAppWidgetIds(b).length > 0) { m.updateAppWidget(b, day(c)); any = true; }
        AlarmManager al = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        PendingIntent wake = PendingIntent.getBroadcast(c, 9, new Intent(c, NextPrayerWidget.class).setAction(NextPrayerWidget.TICK), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        al.cancel(wake);
        Now n = read(c);
        if (!any || n.day == null) { return; }
        long at = n.at + 1500;
        if (Build.VERSION.SDK_INT < 31 || al.canScheduleExactAlarms()) { al.setExactAndAllowWhileIdle(AlarmManager.RTC, at, wake); }
        else { al.setAndAllowWhileIdle(AlarmManager.RTC, at, wake); }
    }
}
