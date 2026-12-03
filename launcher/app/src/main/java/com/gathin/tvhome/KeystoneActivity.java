package com.gathin.tvhome;

import android.app.Activity;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowManager;
import android.widget.Toast;

/** Manual keystone for the HY300 on Android 12 TV. SurfaceFlinger (own patch) reads
 *  persist.display.keystone_{lt,rt,lb,rb}{x,y}: how far each corner moves inwards, in thousandths of the
 *  width or height, 0 to 450. The fifth target moves all corners at once: the projection size. The whole output is deformed, so this test pattern shows the result live.
 *  Setting a system property is a hidden API: it works only in the ROM's platform-signed copy. */
public class KeystoneActivity extends Activity {
    static final String EXTRA_SIZE = "size";
    private static final int SIZE = 4;
    private static final int AUTO = 5;
    private static final int SIZE_MAX = 300;
    private static final String[] CORNERS = {"lt", "rt", "rb", "lb"};
    private static final int STEP = 5;
    private static final int MAX = 450;

    private final int[] x = new int[4];
    private final int[] y = new int[4];
    private int selected;
    private PatternView view;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN
                | WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        for (int i = 0; i < 4; i++) {
            x[i] = KeystoneProps.read(CORNERS[i] + "x");
            y[i] = KeystoneProps.read(CORNERS[i] + "y");
        }
        selected = getIntent().getBooleanExtra(EXTRA_SIZE, false) ? SIZE : AUTO;
        view = new PatternView(this);
        view.setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
        setContentView(view);
    }

    @Override
    public boolean onKeyDown(int code, KeyEvent event) {
        boolean left = selected == 0 || selected == 3;
        boolean top = selected <= 1;
        if (selected == AUTO && (code == KeyEvent.KEYCODE_DPAD_UP || code == KeyEvent.KEYCODE_DPAD_DOWN
                || code == KeyEvent.KEYCODE_DPAD_LEFT || code == KeyEvent.KEYCODE_DPAD_RIGHT)) {
            if (event.getRepeatCount() == 0) {
                AutoKeystoneService.setEnabled(this, !AutoKeystoneService.enabled(this));
                view.invalidate();
                view.postDelayed(this::reload, 2500);
            }
            return true;
        }
        if (selected == SIZE) {
            if (code == KeyEvent.KEYCODE_DPAD_UP || code == KeyEvent.KEYCODE_DPAD_RIGHT) {
                resize(-STEP);
                return true;
            }
            if (code == KeyEvent.KEYCODE_DPAD_DOWN || code == KeyEvent.KEYCODE_DPAD_LEFT) {
                resize(STEP);
                return true;
            }
        }
        switch (code) {
            case KeyEvent.KEYCODE_DPAD_LEFT:
                move(x, 'x', left ? -STEP : STEP);
                return true;
            case KeyEvent.KEYCODE_DPAD_RIGHT:
                move(x, 'x', left ? STEP : -STEP);
                return true;
            case KeyEvent.KEYCODE_DPAD_UP:
                move(y, 'y', top ? -STEP : STEP);
                return true;
            case KeyEvent.KEYCODE_DPAD_DOWN:
                move(y, 'y', top ? STEP : -STEP);
                return true;
            case KeyEvent.KEYCODE_DPAD_CENTER:
            case KeyEvent.KEYCODE_ENTER:
                event.startTracking();
                return true;
            default:
                return super.onKeyDown(code, event);
        }
    }

    @Override
    public boolean onKeyLongPress(int code, KeyEvent event) {
        if (code != KeyEvent.KEYCODE_DPAD_CENTER && code != KeyEvent.KEYCODE_ENTER) return false;
        AutoKeystoneService.setEnabled(this, false);
        for (int i = 0; i < 4; i++) {
            x[i] = 0;
            y[i] = 0;
            write(CORNERS[i] + "x", 0);
            write(CORNERS[i] + "y", 0);
        }
        view.invalidate();
        return true;
    }

    @Override
    public boolean onKeyUp(int code, KeyEvent event) {
        if ((code == KeyEvent.KEYCODE_DPAD_CENTER || code == KeyEvent.KEYCODE_ENTER)
                && event.isTracking() && !event.isCanceled()) {
            selected = (selected + 1) % 6;
            reload();
            view.invalidate();
            return true;
        }
        return super.onKeyUp(code, event);
    }

    private void move(int[] axis, char name, int delta) {
        int value = Math.max(0, Math.min(MAX, axis[selected] + delta));
        // a corner moved by hand would be overwritten at the next tilt
        if (AutoKeystoneService.enabled(this)) AutoKeystoneService.setEnabled(this, false);
        if (value != axis[selected] && write(CORNERS[selected] + name, value)) axis[selected] = value;
        view.invalidate();
    }

    /** Moves the eight offsets by the same amount, so the keystone shape is kept. Positive shrinks. */
    private void resize(int delta) {
        int low = MAX, high = 0;
        for (int i = 0; i < 4; i++) {
            low = Math.min(low, Math.min(x[i], y[i]));
            high = Math.max(high, Math.max(x[i], y[i]));
        }
        delta = delta > 0 ? Math.max(0, Math.min(delta, SIZE_MAX - high)) : Math.max(delta, -low);
        if (delta == 0) return;
        for (int i = 0; i < 4; i++) {
            if (write(CORNERS[i] + "x", x[i] + delta)) x[i] += delta;
            if (write(CORNERS[i] + "y", y[i] + delta)) y[i] += delta;
        }
        view.invalidate();
    }

    private boolean write(String key, int value) {
        if (KeystoneProps.write(key, value)) return true;
        Toast.makeText(this, R.string.keystone_error, Toast.LENGTH_SHORT).show();
        return false;
    }

    /** The service rewrites the corners: read them again so the numbers on screen are current. */
    private void reload() {
        for (int i = 0; i < 4; i++) {
            x[i] = KeystoneProps.read(CORNERS[i] + "x");
            y[i] = KeystoneProps.read(CORNERS[i] + "y");
        }
        view.invalidate();
    }

    /** Border, grid and the selected corner, drawn to the very edges of the screen. */
    private final class PatternView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final int[] names = {R.string.keystone_lt, R.string.keystone_rt,
                R.string.keystone_rb, R.string.keystone_lb};

        PatternView(Context context) {
            super(context);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            float w = getWidth(), h = getHeight(), d = getResources().getDisplayMetrics().density;
            canvas.drawColor(0xFF0B0716);
            paint.setStyle(Paint.Style.STROKE);
            paint.setColor(0x4D00E5FF);
            paint.setStrokeWidth(d);
            for (int i = 1; i < 8; i++) canvas.drawLine(w * i / 8, 0, w * i / 8, h, paint);
            for (int i = 1; i < 6; i++) canvas.drawLine(0, h * i / 6, w, h * i / 6, paint);
            paint.setColor(0xFF00E5FF);
            paint.setStrokeWidth(4 * d);
            canvas.drawRect(2 * d, 2 * d, w - 2 * d, h - 2 * d, paint);

            paint.setStyle(Paint.Style.FILL);
            paint.setColor(0xFFFF2BD6);
            for (int i = 0; i < 4; i++) {
                if (selected != i && selected != SIZE) continue;
                canvas.drawCircle(i == 0 || i == 3 ? 0 : w, i <= 1 ? 0 : h, 40 * d, paint);
            }

            paint.setColor(0xFFE8F6FF);
            paint.setTextAlign(Paint.Align.CENTER);
            paint.setTextSize(24 * d);
            String title = selected == AUTO
                    ? getString(R.string.keystone_auto) + ":   " + getString(AutoKeystoneService.enabled(getContext())
                            ? R.string.keystone_on : R.string.keystone_off)
                    : selected == SIZE
                    ? getString(R.string.keystone_size) + "   " + (100 - (x[0] + x[1]) / 10) + " %"
                    : getString(names[selected]) + "   " + x[selected] + " / " + y[selected];
            canvas.drawText(title, w / 2, h / 2 - 20 * d, paint);
            paint.setTextSize(14 * d);
            canvas.drawText(getString(selected == AUTO ? R.string.keystone_hint_auto : selected == SIZE
                    ? R.string.keystone_hint_size : R.string.keystone_hint_move), w / 2, h / 2 + 14 * d, paint);
            canvas.drawText(getString(R.string.keystone_hint_keys), w / 2, h / 2 + 36 * d, paint);
        }
    }
}
