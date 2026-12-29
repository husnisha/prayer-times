package com.husnisha.awwab;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;

/** Draws the two widgets at the sizes a home screen gives them. */
public class WidgetLook extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        float d = getResources().getDisplayMetrics().density;
        LinearLayout all = new LinearLayout(this);
        all.setOrientation(LinearLayout.VERTICAL);
        all.setBackgroundColor(0xFF9FB4C8);
        all.setPadding((int) (16 * d), (int) (70 * d), (int) (16 * d), 0);
        add(all, WidgetData.small(this).apply(this, all), 160, 150, d);
        add(all, WidgetData.day(this).apply(this, all), 345, 150, d);
        add(all, WidgetData.day(this).apply(this, all), 270, 130, d);
        add(all, WidgetData.small(this).apply(this, all), 140, 120, d);
        setContentView(all);
    }

    private void add(LinearLayout all, View v, int w, int h, float d) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams((int) (w * d), (int) (h * d));
        p.bottomMargin = (int) (14 * d);
        FrameLayout f = new FrameLayout(this);
        f.addView(v, new FrameLayout.LayoutParams(-1, -1));
        all.addView(f, p);
    }
}
