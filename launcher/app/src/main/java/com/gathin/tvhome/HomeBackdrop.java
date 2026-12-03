package com.gathin.tvhome;

import android.app.Activity;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.LayerDrawable;
import android.graphics.drawable.ColorDrawable;
import android.view.View;

import java.io.File;
import java.util.List;

/** Puts the picture Home is showing, slightly dimmed, behind another full screen of the launcher.
 *  Without a readable picture the screen keeps the background its layout gives it. */
final class HomeBackdrop {
    private HomeBackdrop() {}

    static void apply(Activity activity, View root) {
        List<File> files = Config.load(activity).wallpapers;
        if (files.isEmpty()) return;
        String shown = activity.getSharedPreferences("wallpaper_rotation", Activity.MODE_PRIVATE)
                .getString("image", "");
        File file = WallpaperRotation.find(files, shown);
        if (file == null) file = files.get(0);
        BitmapFactory.Options options = new BitmapFactory.Options();
        options.inJustDecodeBounds = true;
        BitmapFactory.decodeFile(file.getPath(), options);
        int width = activity.getResources().getDisplayMetrics().widthPixels;
        options.inSampleSize = 1;
        while (options.outWidth / (options.inSampleSize * 2) >= width) options.inSampleSize *= 2;
        options.inJustDecodeBounds = false;
        options.inPreferredConfig = Bitmap.Config.RGB_565;
        Bitmap bitmap = BitmapFactory.decodeFile(file.getPath(), options);
        if (bitmap == null) return;
        root.setBackground(new LayerDrawable(new Drawable[] {
                new BitmapDrawable(activity.getResources(), bitmap),
                new ColorDrawable(Color.argb(110, 0, 0, 0))}));
    }
}
