package com.gathin.tvhome;

import android.app.Activity;
import android.app.AlertDialog;
import android.os.Bundle;
import android.widget.Toast;

/** The only USB port starts in host mode (pen drives). This switches it to device mode so a PC can
 *  use ADB; the driver cannot switch back, so it lasts until the next restart. */
public final class UsbPcActivity extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle(R.string.usb_pc_title)
                .setMessage(R.string.usb_pc_message)
                .setPositiveButton(android.R.string.ok, (dialog, which) -> enable())
                .setNegativeButton(android.R.string.cancel, null)
                .setOnDismissListener(dialog -> finish())
                .show();
    }

    private void enable() {
        try {
            Class.forName("android.os.SystemProperties")
                    .getMethod("set", String.class, String.class)
                    .invoke(null, "sys.hy300.usbpc", "1");
            Toast.makeText(this, R.string.usb_pc_done, Toast.LENGTH_LONG).show();
        } catch (ReflectiveOperationException | RuntimeException e) {
            Toast.makeText(this, R.string.usb_pc_failed, Toast.LENGTH_LONG).show();
        }
    }
}
