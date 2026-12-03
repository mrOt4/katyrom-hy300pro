package com.gathin.tvhome;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.AlertDialog;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.os.StatFs;
import android.provider.Settings;
import android.text.format.Formatter;
import android.widget.Button;
import java.lang.reflect.Method;

/** Frees memory (stops the apps the user installed) and deletes every app's cache. No user files,
 *  settings or accounts are touched. Needs the platform signature of the HY300 ROM. */
public final class CleanerActivity extends Activity {
    private final Handler handler = new Handler(Looper.getMainLooper());
    private AlertDialog dialog;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        dialog = new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle(R.string.cleaner_title)
                .setMessage(status())
                .setPositiveButton(R.string.cleaner_memory, null)
                .setNeutralButton(R.string.cleaner_cache, null)
                .setNegativeButton(android.R.string.cancel, null)
                .setOnDismissListener(d -> finish())
                .create();
        dialog.show();
        // Set after show() so that the dialog stays open and displays the result.
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> run((Button) v, this::freeMemory));
        dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener(v -> run((Button) v, this::clearCaches));
    }

    @Override
    protected void onDestroy() {
        handler.removeCallbacksAndMessages(null);
        super.onDestroy();
    }

    private void run(Button button, Runnable action) {
        button.setEnabled(false);
        dialog.setMessage(getString(R.string.cleaner_working));
        try {
            action.run();
        } catch (RuntimeException e) {
            dialog.setMessage(getString(R.string.cleaner_failed));
            return;
        }
        // The system needs a moment to end the processes and delete the files.
        handler.postDelayed(() -> {
            dialog.setMessage(getString(R.string.cleaner_done) + "\n\n" + status());
            button.setEnabled(true);
        }, 3000);
    }

    private String status() {
        ActivityManager.MemoryInfo memory = new ActivityManager.MemoryInfo();
        getSystemService(ActivityManager.class).getMemoryInfo(memory);
        long storage = new StatFs(Environment.getDataDirectory().getPath()).getAvailableBytes();
        return getString(R.string.cleaner_status, Formatter.formatShortFileSize(this, memory.availMem),
                Formatter.formatShortFileSize(this, storage));
    }

    private void freeMemory() {
        ActivityManager manager = getSystemService(ActivityManager.class);
        String keyboard = Settings.Secure.getString(getContentResolver(), Settings.Secure.DEFAULT_INPUT_METHOD);
        Method forceStop = method(ActivityManager.class, "forceStopPackage", 1);
        for (ApplicationInfo app : getPackageManager().getInstalledApplications(0)) {
            String name = app.packageName;
            if (name.equals(getPackageName()) || (keyboard != null && keyboard.startsWith(name + "/"))) continue;
            if ((app.flags & ApplicationInfo.FLAG_SYSTEM) == 0) {
                invoke(forceStop, manager, name);
            } else {
                // Part of the ROM (casting, Google services): only drop processes that are idle.
                manager.killBackgroundProcesses(name);
            }
        }
    }

    private void clearCaches() {
        PackageManager packages = getPackageManager();
        Method delete = method(PackageManager.class, "deleteApplicationCacheFiles", 2);
        for (ApplicationInfo app : packages.getInstalledApplications(0)) {
            invoke(delete, packages, app.packageName, null);
        }
    }

    private static Method method(Class<?> type, String name, int parameters) {
        for (Method method : type.getMethods()) {
            if (method.getName().equals(name) && method.getParameterTypes().length == parameters) return method;
        }
        throw new IllegalStateException(name);
    }

    private static void invoke(Method method, Object target, Object... arguments) {
        try {
            method.invoke(target, arguments);
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException(e);
        }
    }
}
