package com.gathin.tvhome;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import android.os.Bundle;
import android.provider.Settings;
import android.text.format.DateFormat;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;
import java.util.function.Supplier;

/** First-run setup of the HY300: shown once by the launcher, and again from its menu. Language, network
 *  and time open the system screens; size and keystone open {@link KeystoneActivity}. */
public class SetupActivity extends Activity {
    private static final String PREFS = "hy300_setup";
    private static final String DONE = "done";

    private final List<Runnable> refresh = new ArrayList<>();

    static boolean needed(Context context) {
        return android.os.Build.MODEL.startsWith("HY300")
                && !context.getSharedPreferences(PREFS, MODE_PRIVATE).getBoolean(DONE, false);
    }

    /** The HY300 ROM ships no setup wizard of its own and Home is already this launcher, so nothing else
     *  marks the device as set up. Until it is, Android ignores the Home key and blocks developer options. */
    static void markProvisioned(Context context) {
        if (!android.os.Build.MODEL.startsWith("HY300")) return;
        android.content.ContentResolver resolver = context.getContentResolver();
        try {
            if (Settings.Global.getInt(resolver, Settings.Global.DEVICE_PROVISIONED, 0) == 0) {
                Settings.Global.putInt(resolver, Settings.Global.DEVICE_PROVISIONED, 1);
                // First boot only: shorter animations suit this 1 GB device; the user can change them later.
                Settings.Global.putFloat(resolver, Settings.Global.WINDOW_ANIMATION_SCALE, 0.5f);
                Settings.Global.putFloat(resolver, Settings.Global.TRANSITION_ANIMATION_SCALE, 0.5f);
                Settings.Global.putFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 0.5f);
            }
            Settings.Secure.putInt(resolver, "user_setup_complete", 1);
            Settings.Secure.putInt(resolver, "tv_user_setup_complete", 1);
        } catch (SecurityException e) {
            android.util.Log.w("SetupActivity", "Cannot mark the device as set up", e);
        }
    }

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        setContentView(R.layout.activity_setup);
        HomeBackdrop.apply(this, findViewById(R.id.setup_root));
        LinearLayout list = findViewById(R.id.setup_rows);
        View first = row(list, R.string.setup_language, () -> Locale.getDefault().getDisplayName(),
                new Intent(Settings.ACTION_LOCALE_SETTINGS));
        row(list, R.string.setup_network, this::network, new Intent(Settings.ACTION_WIFI_SETTINGS));
        row(list, R.string.setup_time,
                () -> DateFormat.getTimeFormat(this).format(new Date()) + " · " + TimeZone.getDefault().getID(),
                new Intent(Settings.ACTION_DATE_SETTINGS));
        row(list, R.string.keystone_size, () -> "",
                new Intent(this, KeystoneActivity.class).putExtra(KeystoneActivity.EXTRA_SIZE, true));
        row(list, R.string.keystone, () -> "", new Intent(this, KeystoneActivity.class));
        try {
            getPackageManager().getPackageInfo(GoogleRegisterActivity.GSF, 0);
            row(list, R.string.google_title, () -> "", new Intent(this, GoogleRegisterActivity.class));
            googleReset(list);
        } catch (android.content.pm.PackageManager.NameNotFoundException ignored) {
            // ROM without Google
        }
        findViewById(R.id.setup_finish).setOnClickListener(v -> finish());
        first.requestFocus();
    }

    @Override
    protected void onResume() {
        super.onResume();
        for (Runnable r : refresh) r.run();
    }

    @Override
    public void finish() {
        // Leaving by "Finish" or Back counts as done; the menu entry opens it again.
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putBoolean(DONE, true).apply();
        super.finish();
    }

    /** When the first Google check-in fails, Play services waits a long time before retrying and no device
     *  number appears. Clearing GSF and Play services restarts it; Wi-Fi, time and other apps are untouched. */
    private void googleReset(ViewGroup list) {
        View button = row(list, R.string.google_reset, () -> "", null);
        button.setOnClickListener(v -> new android.app.AlertDialog.Builder(this)
                .setTitle(R.string.google_reset)
                .setMessage(R.string.google_reset_confirm)
                .setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(android.R.string.ok, (dialog, which) -> clearGoogleAndReboot())
                .show());
        TextView note = new TextView(this);
        note.setText(R.string.google_reset_note);
        note.setTextColor(getColor(R.color.neon_dim));
        note.setTextSize(12);
        note.setPadding(Math.round(18 * getResources().getDisplayMetrics().density), 0, 0, 0);
        list.addView(note);
    }

    private void clearGoogleAndReboot() {
        try {
            // Hidden API, usable because the ROM signs this launcher with the platform key.
            java.lang.reflect.Method clear = android.content.pm.PackageManager.class.getMethod(
                    "clearApplicationUserData", String.class,
                    Class.forName("android.content.pm.IPackageDataObserver"));
            clear.invoke(getPackageManager(), GoogleRegisterActivity.GSF, null);
            clear.invoke(getPackageManager(), "com.google.android.gms", null);
        } catch (ReflectiveOperationException | SecurityException e) {
            android.util.Log.w("SetupActivity", "Cannot clear Google services", e);
            android.widget.Toast.makeText(this, R.string.not_available, android.widget.Toast.LENGTH_LONG).show();
            return;
        }
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putBoolean(DONE, true).apply();
        // Both clears run asynchronously: give them time before restarting.
        new android.os.Handler(getMainLooper()).postDelayed(
                () -> getSystemService(android.os.PowerManager.class).reboot(null), 6000);
    }

    private String network() {
        ConnectivityManager manager = getSystemService(ConnectivityManager.class);
        NetworkCapabilities caps = manager.getNetworkCapabilities(manager.getActiveNetwork());
        return getString(caps != null && caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                ? R.string.setup_connected : R.string.setup_offline);
    }

    private View row(ViewGroup list, int label, Supplier<String> value, Intent intent) {
        View row = getLayoutInflater().inflate(R.layout.item_setup, list, false);
        ((TextView) row.findViewById(R.id.setup_label)).setText(label);
        TextView detail = row.findViewById(R.id.setup_value);
        refresh.add(() -> detail.setText(value.get()));
        row.setOnClickListener(v -> {
            try {
                startActivity(intent);
            } catch (ActivityNotFoundException e) {
                startActivity(new Intent(Settings.ACTION_SETTINGS));
            }
        });
        list.addView(row);
        return row;
    }
}
