package com.gathin.tvhome;

import android.app.Activity;
import android.graphics.ImageDecoder;
import android.graphics.drawable.AnimatedImageDrawable;
import android.graphics.drawable.Drawable;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.WindowManager;
import android.widget.ImageView;
import android.widget.Toast;

import java.io.File;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** Full-screen pictures; left and right go through the pictures of the same folder. */
public class ImageActivity extends Activity {
    static final String EXTRA_PATH = "path";
    private static final int MAX_WIDTH = 1280, MAX_HEIGHT = 720;

    private final List<File> images = new ArrayList<>();
    private ImageView view;
    private int index;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        view = new ImageView(this);
        view.setScaleType(ImageView.ScaleType.FIT_CENTER);
        view.setBackgroundColor(0xFF000000);
        setContentView(view);
        File first = new File(String.valueOf(getIntent().getStringExtra(EXTRA_PATH)));
        File[] files = first.getParentFile() == null ? null : first.getParentFile().listFiles();
        if (files != null) {
            Arrays.sort(files, (a, b) -> a.getName().compareToIgnoreCase(b.getName()));
            for (File file : files) {
                if (file.isFile() && !file.isHidden() && FilesActivity.is(file, FilesActivity.IMAGES)) images.add(file);
            }
        }
        index = Math.max(0, images.indexOf(first));
        show();
    }

    @Override
    public boolean onKeyDown(int code, KeyEvent event) {
        if (images.isEmpty()
                || (code != KeyEvent.KEYCODE_DPAD_LEFT && code != KeyEvent.KEYCODE_DPAD_RIGHT)) {
            return super.onKeyDown(code, event);
        }
        int step = code == KeyEvent.KEYCODE_DPAD_RIGHT ? 1 : images.size() - 1;
        index = (index + step) % images.size();
        show();
        return true;
    }

    private void show() {
        if (images.isEmpty()) return;
        try {
            // Decoded no larger than the panel: the projector has 1 GB of RAM.
            Drawable drawable = ImageDecoder.decodeDrawable(ImageDecoder.createSource(images.get(index)),
                    (decoder, info, source) -> {
                        float scale = Math.min((float) MAX_WIDTH / info.getSize().getWidth(),
                                (float) MAX_HEIGHT / info.getSize().getHeight());
                        if (scale < 1) {
                            decoder.setTargetSize(Math.max(1, Math.round(info.getSize().getWidth() * scale)),
                                    Math.max(1, Math.round(info.getSize().getHeight() * scale)));
                        }
                    });
            view.setImageDrawable(drawable);
            if (drawable instanceof AnimatedImageDrawable) ((AnimatedImageDrawable) drawable).start();
        } catch (IOException | RuntimeException e) {
            view.setImageDrawable(null);
            Toast.makeText(this, R.string.files_unsupported, Toast.LENGTH_SHORT).show();
        }
    }
}
