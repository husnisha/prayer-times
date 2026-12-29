package com.husnisha.awwab;

import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.util.Base64;
import androidx.core.content.FileProvider;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.lang.ref.WeakReference;

/** What the page asks of the phone, under the same names as in the iPhone app. */
@CapacitorPlugin(name = "AwwabBridge")
public class AwwabBridgePlugin extends Plugin {

    private static WeakReference<AwwabBridgePlugin> live = new WeakReference<>(null);

    @Override
    public void load() { live = new WeakReference<>(this); }

    /** Says to the page that a shortcut or a widget was touched. */
    static void tell() {
        AwwabBridgePlugin p = live.get();
        if (p != null) { p.notifyListeners("action", new JSObject()); }
    }

    /** Thirty days of times, for the widgets. */
    @PluginMethod
    public void saveWidgetData(PluginCall call) {
        String json = call.getString("json");
        if (json == null) { call.reject("no data"); return; }
        WidgetData.save(getContext(), json);
        WidgetData.refresh(getContext());
        JSObject r = new JSObject();
        r.put("saved", true);
        call.resolve(r);
    }

    @PluginMethod
    public void takeLaunchAction(PluginCall call) {
        JSObject r = new JSObject();
        if (MainActivity.pending != null) { r.put("name", MainActivity.pending); MainActivity.pending = null; }
        call.resolve(r);
    }

    @PluginMethod
    public void sharePicture(PluginCall call) { share(call, "image/png", "Awwab.png"); }

    @PluginMethod
    public void shareFile(PluginCall call) { share(call, "application/json", "Awwab.json"); }

    private void share(PluginCall call, String type, String fallback) {
        String data = call.getString("data");
        if (data == null || data.isEmpty()) { call.reject("the file is missing"); return; }
        String name = new File(call.getString("name", fallback)).getName();
        File dir = new File(getContext().getCacheDir(), "shared");
        File file = new File(dir, name);
        try {
            byte[] bytes = Base64.decode(data, Base64.DEFAULT);
            if (!dir.isDirectory() && !dir.mkdirs()) { throw new IOException("no folder"); }
            File[] old = dir.listFiles();
            if (old != null) { for (File f : old) { f.delete(); } }
            try (FileOutputStream out = new FileOutputStream(file)) { out.write(bytes); }
        } catch (IOException | IllegalArgumentException e) {
            call.reject("the file could not be written");
            return;
        }
        Uri uri = FileProvider.getUriForFile(getContext(), getContext().getPackageName() + ".fileprovider", file);
        Intent send = new Intent(Intent.ACTION_SEND);
        send.setType(type);
        send.putExtra(Intent.EXTRA_STREAM, uri);
        send.setClipData(ClipData.newRawUri(name, uri));
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        Intent choose = Intent.createChooser(send, null);
        choose.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        // Saving in the phone's files is offered beside the apps to share with.
        Intent keep = new Intent(getContext(), SaveActivity.class);
        keep.setData(uri).putExtra("type", type).putExtra("name", name).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        choose.putExtra(Intent.EXTRA_INITIAL_INTENTS, new Intent[] { keep });
        try {
            getActivity().startActivity(choose);
            JSObject r = new JSObject();
            r.put("completed", true);
            call.resolve(r);
        } catch (ActivityNotFoundException e) {
            call.reject("nothing to share with");
        }
    }

    /** A recitation began or ended: while one plays, a service keeps the app awake with the screen off. */
    @PluginMethod
    public void playing(PluginCall call) {
        if (Boolean.TRUE.equals(call.getBoolean("on", false))) { PlaybackService.start(getContext(), call.getString("title", "")); }
        else { PlaybackService.stop(getContext()); }
        call.resolve();
    }

    /** From the button in the notification of the recitation. */
    static void pause() {
        AwwabBridgePlugin p = live.get();
        if (p == null || p.getBridge() == null) { return; }
        p.getBridge().executeOnMainThread(() -> p.getBridge().getWebView().evaluateJavascript("window.NativePause && window.NativePause()", null));
    }
}
