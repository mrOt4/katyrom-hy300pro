package com.gathin.tvhome;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.provider.Settings;
import android.view.View;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

/**
 * The panel the remote's Settings button opens when {@code settings_key_panel} is on (HomeKeyService):
 * a few glass rows under the Settings pill, over Home or whatever app is playing. Translucent and in a
 * task of its own, so the app behind keeps running and Back returns to it. Pressing Settings again
 * closes the panel.
 */
public final class QuickSettingsActivity extends Activity {
    @Override
    protected void attachBaseContext(android.content.Context base) {
        super.attachBaseContext(LauncherLocale.wrap(base));   // locale
    }


    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        setContentView(R.layout.activity_quick_settings);
        if (getResources().getBoolean(R.bool.rtl_menu_bar)) {
            View panel = findViewById(R.id.panel);
            android.widget.FrameLayout.LayoutParams position =
                    (android.widget.FrameLayout.LayoutParams) panel.getLayoutParams();
            position.gravity = android.view.Gravity.TOP | android.view.Gravity.LEFT;
            int inset = position.getMarginEnd();
            position.setMarginEnd(0);
            position.setMargins(inset, position.topMargin, 0, position.bottomMargin);
            panel.setLayoutParams(position);
        }
        findViewById(R.id.scrim).setOnClickListener(v -> finish());
        LinearLayout rows = findViewById(R.id.rows);
        // Projector (HY300 / Allwinner H713): keystone, zoom, projection mode and the HDMI/AV source picker.
        // Rows appear only where the firmware has those screens, so the launcher still works on a plain TV.
        for (Intent p : ProjectorActions.all(this)) {
            if (p.hasExtra(ProjectorActions.EXTRA_ROW)) {
                int r = p.getIntExtra(ProjectorActions.EXTRA_ROW, 0);
                if (r == ProjectorActions.ROW_SOURCES) continue;   // Inputs already has its own entry on Home
                addRow(rows, R.drawable.ic_picture,
                        r == ProjectorActions.ROW_KEYSTONE ? R.string.keystone
                    : r == ProjectorActions.ROW_SETUP ? R.string.setup_title
                    : r == ProjectorActions.ROW_FILES ? R.string.files_title
                    : r == ProjectorActions.ROW_CLEANER ? R.string.cleaner_title
                    : r == ProjectorActions.ROW_GOOGLE ? R.string.google_title
                    : r == ProjectorActions.ROW_USB_PC ? R.string.usb_pc_title : R.string.projector_projection,
                        0, p);
            }
        }
        // Hotack (com.htc.htcsettings) screens, reached directly so its blue home menu is never shown.
        Intent net = hotack("action.htcsettings.networking");
        addRow(rows, R.drawable.ic_wifi, R.string.quick_network, 0,
                net != null ? net : SystemSettings.intent(this, Settings.ACTION_WIFI_SETTINGS));
        Intent bt = hotack("action.htcsettings.bluetooth");
        if (bt != null) addRow(rows, R.drawable.ic_bluetooth, R.string.hy300_bluetooth, 0, bt);
        Intent lang = hotack("action.htcsettings.language");
        if (lang != null) addRow(rows, R.drawable.ic_language, R.string.hy300_language, 0, lang);
        Intent time = hotack("action.htcsettings.time");
        if (time != null) addRow(rows, R.drawable.ic_clock, R.string.hy300_datetime, 0, time);
        Intent about = hotack("action.htcsettings.deviceinfo");
        if (about != null) addRow(rows, R.drawable.ic_info, R.string.hy300_about, 0, about);
        addRow(rows, R.drawable.ic_settings, R.string.tv_settings, 0, SystemSettings.intent(this, Settings.ACTION_SETTINGS));
        // Through Home, so it rebuilds with the new choices when Launcher settings closes.
        addRow(rows, R.drawable.ic_home_settings, R.string.launcher_settings, 0,
                new Intent(this, MainActivity.class).setAction(MainActivity.ACTION_LAUNCHER_SETTINGS));
        rows.getChildAt(0).requestFocus();
    }

    /** An action of the Hotack settings app, or null where this firmware does not have it. */
    private Intent hotack(String action) {
        Intent i = new Intent(action).setPackage("com.htc.htcsettings");
        return getPackageManager().resolveActivity(i, 0) != null ? i : null;
    }

    /** Settings pressed again while the panel is up. */
    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        finish();
    }

    /** Anything else taking the screen (Home, an app, a screensaver) closes the panel. */
    @Override
    @SuppressWarnings("deprecation")
    protected void onPause() {
        super.onPause();
        finish();
        overridePendingTransition(0, 0);
    }

    private void addRow(LinearLayout rows, int icon, int title, int status, Intent target) {
        View row = getLayoutInflater().inflate(R.layout.item_input, rows, false);
        ((ImageView) row.findViewById(R.id.icon)).setImageResource(icon);
        ((TextView) row.findViewById(R.id.title)).setText(title);
        row.findViewById(R.id.dot).setVisibility(View.GONE);
        TextView hint = row.findViewById(R.id.status);
        if (status != 0) hint.setText(status);
        else hint.setVisibility(View.GONE);
        row.setOnClickListener(v -> {
            try {
                startActivity(target.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            } catch (ActivityNotFoundException | SecurityException e) {
                Toast.makeText(this, R.string.not_available, Toast.LENGTH_SHORT).show();
            }
            finish();
        });
        rows.addView(row);
    }
}
