package com.husnisha.awwab;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.widget.Toast;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/** Asks where to keep a picture or a backup, and writes it there. */
public class SaveActivity extends Activity {

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        if (state != null) { return; }
        Intent make = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        make.addCategory(Intent.CATEGORY_OPENABLE);
        make.setType(getIntent().getStringExtra("type"));
        make.putExtra(Intent.EXTRA_TITLE, getIntent().getStringExtra("name"));
        try { startActivityForResult(make, 1); } catch (ActivityNotFoundException e) { finish(); }
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        Uri from = getIntent().getData(), to = data == null ? null : data.getData();
        if (result == RESULT_OK && from != null && to != null) {
            try (InputStream in = getContentResolver().openInputStream(from); OutputStream out = getContentResolver().openOutputStream(to)) {
                byte[] part = new byte[65536];
                int n;
                while ((n = in.read(part)) > 0) { out.write(part, 0, n); }
                Toast.makeText(this, R.string.saved, Toast.LENGTH_SHORT).show();
            } catch (IOException | RuntimeException e) {
                Toast.makeText(this, R.string.not_saved, Toast.LENGTH_LONG).show();
            }
        }
        finish();
    }
}
