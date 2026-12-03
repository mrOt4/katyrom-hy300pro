package com.gathin.tvhome;

import android.app.Activity;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.widget.TextView;

/** The ROM is not Google certified: each owner registers the device once. This shows the number to type
 *  and a QR code to Google's registration page, so no PC or extra app is needed. The number is private:
 *  it is only drawn on screen, never stored or logged. */
public final class GoogleRegisterActivity extends Activity {
    static final String GSF = "com.google.android.gsf";

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        setContentView(R.layout.activity_google_register);
        HomeBackdrop.apply(this, findViewById(R.id.google_root));
        findViewById(R.id.google_close).setOnClickListener(v -> finish());
        findViewById(R.id.google_close).requestFocus();
    }

    @Override
    protected void onResume() {
        super.onResume();
        refresh.run();
    }

    @Override
    protected void onPause() {
        findViewById(R.id.google_id).removeCallbacks(refresh);
        super.onPause();
    }

    /** Google hands the number out some time after the network comes up: keep asking while on screen. */
    private final Runnable refresh = new Runnable() {
        @Override
        public void run() {
            TextView view = findViewById(R.id.google_id);
            String id = deviceId();
            view.setText(id == null ? getString(R.string.google_id_missing) : id);
            view.setTextSize(id == null ? 15 : 24);
            view.removeCallbacks(this);
            if (id == null) view.postDelayed(this, 5000);
        }
    };

    private String deviceId() {
        try (Cursor c = getContentResolver().query(Uri.parse("content://com.google.android.gsf.gservices"),
                null, null, new String[] {"android_id"}, null)) {
            if (c == null || !c.moveToFirst() || c.getColumnCount() < 2) return null;
            String id = c.getString(1);
            return id == null || id.isEmpty() || id.equals("0") ? null : id;
        } catch (RuntimeException e) {
            return null;
        }
    }
}
