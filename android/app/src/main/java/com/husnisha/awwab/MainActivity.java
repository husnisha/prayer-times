package com.husnisha.awwab;

import android.content.Intent;
import android.graphics.Color;
import android.os.Bundle;
import android.view.View;
import androidx.activity.OnBackPressedCallback;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import com.getcapacitor.BridgeActivity;

/** The one screen of the app: the page, kept clear of the system bars, with the phone's Back button closing its windows. */
public class MainActivity extends BridgeActivity {

    static final String ACTION = "awwab.action";
    /** What a shortcut or a widget asked for, until the page takes it. */
    static String pending;

    @Override
    public void onCreate(Bundle state) {
        registerPlugin(AwwabBridgePlugin.class);
        super.onCreate(state);

        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        View content = findViewById(android.R.id.content);
        content.setBackgroundColor(Color.parseColor("#0a1220"));
        WindowInsetsControllerCompat bars = WindowCompat.getInsetsController(getWindow(), content);
        bars.setAppearanceLightStatusBars(false);
        bars.setAppearanceLightNavigationBars(false);
        ViewCompat.setOnApplyWindowInsetsListener(content, (v, all) -> {
            Insets in = all.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout() | WindowInsetsCompat.Type.ime());
            v.setPadding(in.left, in.top, in.right, in.bottom);
            return WindowInsetsCompat.CONSUMED;
        });

        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (getBridge() == null || getBridge().getWebView() == null) { moveTaskToBack(true); return; }
                getBridge().getWebView().evaluateJavascript("(window.NativeBack && window.NativeBack()) ? 1 : 0", closed -> {
                    // Nothing was open: leave the app without ending it, so that a recitation goes on.
                    if (!"1".equals(closed)) { moveTaskToBack(true); }
                });
            }
        });
        take(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        take(intent);
    }

    private void take(Intent intent) {
        if (intent == null || !intent.hasExtra(ACTION)) { return; }
        pending = intent.getStringExtra(ACTION);
        intent.removeExtra(ACTION);
        AwwabBridgePlugin.tell();
    }
}
