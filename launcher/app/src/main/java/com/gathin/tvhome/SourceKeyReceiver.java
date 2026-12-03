package com.gathin.tvhome;

import android.content.ActivityNotFoundException;
import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.view.KeyEvent;
import android.widget.Toast;

/** The remote's Source and keystone buttons, delivered by the ROM as global keys: Source opens the projector's
 *  one HDMI input, the other the keystone screen. */
public final class SourceKeyReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        KeyEvent event = intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT);
        if (event == null || event.getAction() != KeyEvent.ACTION_UP) return;
        if (event.getKeyCode() == KeyEvent.KEYCODE_BUTTON_16) {
            context.startActivity(new Intent(context, KeystoneActivity.class)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP));
            return;
        }
        if (event.getKeyCode() != KeyEvent.KEYCODE_TV_INPUT) return;
        // Same route as the Inputs menu: the factory player named in input_direct ("package/.Activity|extra|HW1=HDMI1").
        // This firmware cannot open the input through ACTION_VIEW on its channel URI.
        String[] f = context.getString(R.string.input_direct).trim().split("\\|");
        ComponentName player = f.length == 3 ? ComponentName.unflattenFromString(f[0]) : null;
        int eq = f.length == 3 ? f[2].indexOf('=') : -1;
        if (player != null && eq > 0) {
            try {
                context.startActivity(new Intent().setComponent(player)
                        .putExtra(f[1], f[2].substring(eq + 1).split(",")[0].trim())
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                return;
            } catch (ActivityNotFoundException | SecurityException e) {
                // report below
            }
        }
        Toast.makeText(context, R.string.not_available, Toast.LENGTH_SHORT).show();
    }
}
