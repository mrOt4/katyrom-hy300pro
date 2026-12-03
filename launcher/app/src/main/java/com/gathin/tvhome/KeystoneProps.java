package com.gathin.tvhome;

/** The eight persist.display.keystone_* properties read by our SurfaceFlinger. Setting a system property is
 *  a hidden API: it works only in the ROM's platform-signed copy. */
final class KeystoneProps {
    static final String[] KEYS = {"ltx", "lty", "rtx", "rty", "lbx", "lby", "rbx", "rby"};
    private static final String PREFIX = "persist.display.keystone_";

    private KeystoneProps() {}

    static int read(String key) {
        try {
            Object v = Class.forName("android.os.SystemProperties")
                    .getMethod("getInt", String.class, int.class).invoke(null, PREFIX + key, 0);
            return Math.max(0, Math.min(450, (Integer) v));
        } catch (ReflectiveOperationException e) {
            return 0;
        }
    }

    static boolean write(String key, int value) {
        try {
            Class.forName("android.os.SystemProperties")
                    .getMethod("set", String.class, String.class)
                    .invoke(null, PREFIX + key, Integer.toString(value));
            return true;
        } catch (ReflectiveOperationException | RuntimeException e) {
            return false;
        }
    }
}
