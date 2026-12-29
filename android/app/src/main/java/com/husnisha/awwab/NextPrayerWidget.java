package com.husnisha.awwab;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;

/** The next prayer, its time and the time left. */
public class NextPrayerWidget extends AppWidgetProvider {

    static final String TICK = "com.husnisha.awwab.TICK";

    @Override
    public void onReceive(Context c, Intent i) {
        String a = i.getAction();
        if (TICK.equals(a) || Intent.ACTION_TIME_CHANGED.equals(a) || Intent.ACTION_TIMEZONE_CHANGED.equals(a) || Intent.ACTION_BOOT_COMPLETED.equals(a) || Intent.ACTION_MY_PACKAGE_REPLACED.equals(a)) { WidgetData.refresh(c); }
        else { super.onReceive(c, i); }
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) { WidgetData.refresh(c); }
}
