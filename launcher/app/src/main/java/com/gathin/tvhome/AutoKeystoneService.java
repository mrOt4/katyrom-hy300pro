package com.gathin.tvhome;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.Parcel;
import java.io.BufferedReader;
import java.io.FileReader;
import java.io.IOException;

/** Automatic keystone of the HY300: reads the tilt sensor once a second and, once the projector has been
 *  still for a moment at a new angle, writes the eight corner offsets. Runs in the foreground so it also
 *  works while another app is playing. Needs the ROM's platform-signed copy. */
public class AutoKeystoneService extends Service {
    private static final String SENSOR = "/sys/devices/platform/prj343x/sensor_angle";
    private static final String PREFS = "hy300", KEY = "auto_keystone";
    private static final long PERIOD_MS = 1000;
    private static final int MIN_CHANGE = 2, MAX_ANGLE = 45, NONE = 1000;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private int previous = NONE, applied = NONE;

    private final Runnable poll = new Runnable() {
        @Override
        public void run() {
            int angle = read();
            // two close readings in a row: not while the projector is being moved
            if (angle != NONE && previous != NONE && Math.abs(angle - previous) <= 1
                    && Math.abs(angle) < MAX_ANGLE
                    && (applied == NONE || Math.abs(angle - applied) >= MIN_CHANGE)) {
                apply(angle);
            }
            previous = angle;
            handler.postDelayed(this, PERIOD_MS);
        }
    };

    static boolean enabled(Context context) {
        return context.getSharedPreferences(PREFS, MODE_PRIVATE).getBoolean(KEY, true);
    }

    static void setEnabled(Context context, boolean on) {
        context.getSharedPreferences(PREFS, MODE_PRIVATE).edit().putBoolean(KEY, on).apply();
        Intent service = new Intent(context, AutoKeystoneService.class);
        if (on) context.startForegroundService(service);
        else context.stopService(service);
    }

    static void startIfEnabled(Context context) {
        if (android.os.Build.MODEL.startsWith("HY300") && enabled(context)) {
            context.startForegroundService(new Intent(context, AutoKeystoneService.class));
        }
    }

    @Override
    public void onCreate() {
        super.onCreate();
        NotificationChannel channel = new NotificationChannel(KEY, getString(R.string.keystone_auto),
                NotificationManager.IMPORTANCE_MIN);
        getSystemService(NotificationManager.class).createNotificationChannel(channel);
        startForeground(1, new Notification.Builder(this, KEY)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(getString(R.string.keystone_auto))
                .build());
        handler.post(poll);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        handler.removeCallbacks(poll);
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    private static int read() {
        try (BufferedReader in = new BufferedReader(new FileReader(SENSOR))) {
            return Integer.parseInt(in.readLine().trim());
        } catch (IOException | RuntimeException e) {
            return NONE;
        }
    }

    private void apply(int angle) {
        int margin = 450;   // the smallest offset is the picture size chosen by hand
        for (String key : KeystoneProps.KEYS) margin = Math.min(margin, KeystoneProps.read(key));
        int[] values = KeystoneMath.corners(angle, margin);
        for (int i = 0; i < values.length; i++) {
            if (!KeystoneProps.write(KeystoneProps.KEYS[i], values[i])) return;
        }
        applied = angle;
        repaint();
    }

    /** SurfaceFlinger reads the properties when it draws: ask for a frame, the screen may be still. */
    private static void repaint() {
        Parcel data = Parcel.obtain();
        try {
            IBinder flinger = (IBinder) Class.forName("android.os.ServiceManager")
                    .getMethod("getService", String.class).invoke(null, "SurfaceFlinger");
            data.writeInterfaceToken("android.ui.ISurfaceComposer");
            flinger.transact(1004, data, null, 0);
        } catch (ReflectiveOperationException | android.os.RemoteException | RuntimeException e) {
            android.util.Log.w("AutoKeystone", "repaint failed", e);
        } finally {
            data.recycle();
        }
    }
}
