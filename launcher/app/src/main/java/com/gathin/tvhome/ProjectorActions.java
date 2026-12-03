package com.gathin.tvhome;

import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import java.util.ArrayList;
import java.util.List;

/** Entry points of the Magcubic HY300 (Allwinner H713) firmware, found in the stock apps' manifests:
 *  - action.htcsettings.prjsettings: "Projection settings" (screen zoom, projection mode, keystone correction),
 *    exported by com.htc.htcsettings, checked live on the projector.
 *  - com.softwinner.awsource/.MainActivity: the HDMI1/2/3 + CVBS1/2 source selector overlay.
 *  The physical keystone/focus keys are handled by the framework's window manager, not by Home. */
final class ProjectorActions {
    private ProjectorActions() {}

    static final String EXTRA_ROW = "hy300_row";
    static final int ROW_PROJECTION = 1;
    static final int ROW_SOURCES = 2;
    static final int ROW_KEYSTONE = 3;
    static final int ROW_SETUP = 4;
    static final int ROW_FILES = 5;
    static final int ROW_USB_PC = 6;
    static final int ROW_CLEANER = 7;
    static final int ROW_GOOGLE = 8;
    static final String PROJECTION_ACTION = "action.htcsettings.prjsettings";
    static final ComponentName SOURCES = new ComponentName("com.softwinner.awsource", "com.softwinner.awsource.MainActivity");

    /** Intents for the rows that this firmware can actually open; empty on any other device. */
    static List<Intent> all(Context context) {
        PackageManager pm = context.getPackageManager();
        List<Intent> rows = new ArrayList<>();
        Intent projection = new Intent(PROJECTION_ACTION);
        if (pm.resolveActivity(projection, PackageManager.MATCH_DEFAULT_ONLY) != null) {
            rows.add(projection.putExtra(EXTRA_ROW, ROW_PROJECTION));
        }
        // Our own keystone screen, where the ROM has no vendor projection settings (Android 12 TV).
        if (rows.isEmpty() && android.os.Build.MODEL.startsWith("HY300")) {
            rows.add(new Intent(context, KeystoneActivity.class).putExtra(EXTRA_ROW, ROW_KEYSTONE));
            rows.add(new Intent(context, SetupActivity.class).putExtra(EXTRA_ROW, ROW_SETUP));
            try {   // registration screen only where Google services are installed
                pm.getPackageInfo(GoogleRegisterActivity.GSF, 0);
                rows.add(new Intent(context, GoogleRegisterActivity.class).putExtra(EXTRA_ROW, ROW_GOOGLE));
            } catch (PackageManager.NameNotFoundException ignored) {
                // ROM without Google
            }
            rows.add(new Intent(context, FilesActivity.class).putExtra(EXTRA_ROW, ROW_FILES));
            rows.add(new Intent(context, CleanerActivity.class).putExtra(EXTRA_ROW, ROW_CLEANER));
            rows.add(new Intent(context, UsbPcActivity.class).putExtra(EXTRA_ROW, ROW_USB_PC));
        }
        try {
            pm.getPackageInfo(SOURCES.getPackageName(), 0);
            rows.add(new Intent().setComponent(SOURCES).putExtra(EXTRA_ROW, ROW_SOURCES));
        } catch (PackageManager.NameNotFoundException ignored) {
            // not a projector firmware
        }
        return rows;
    }
}
